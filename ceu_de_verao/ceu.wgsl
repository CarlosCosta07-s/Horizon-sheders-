// Céu, nuvens pintadas, rastro de avião e estrelas. Desenhado em metade da resolução.
override qualidade_nuvens: u32 = 1u;
override nuvens_mc: bool = false;
override rastro_aviao: bool = true;

fn sorteio(p: vec3<f32>) -> f32 {
    var q = fract(p * 0.1031);
    q += dot(q, q.zyx + 31.32);
    return fract((q.x + q.y) * q.z);
}

fn ruido(p: vec3<f32>) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = mix(sorteio(i), sorteio(i + vec3<f32>(1.0, 0.0, 0.0)), u.x);
    let b = mix(sorteio(i + vec3<f32>(0.0, 1.0, 0.0)), sorteio(i + vec3<f32>(1.0, 1.0, 0.0)), u.x);
    let c = mix(sorteio(i + vec3<f32>(0.0, 0.0, 1.0)), sorteio(i + vec3<f32>(1.0, 0.0, 1.0)), u.x);
    let d = mix(sorteio(i + vec3<f32>(0.0, 1.0, 1.0)), sorteio(i + vec3<f32>(1.0, 1.0, 1.0)), u.x);
    return mix(mix(a, b, u.y), mix(c, d, u.y), u.z);
}

// Quanta luz uma face de nuvem recebe: topo claro, lados pelo sol, base menos.
fn luz_nuvem(normal: vec3<f32>, altura: f32) -> f32 {
    let ao_sol = max(dot(normal, frame.light_direction), 0.0);
    return clamp(0.22 + 0.48 * altura + 0.28 * max(normal.y, 0.0) + 0.32 * ao_sol - 0.18 * max(-normal.y, 0.0), 0.0, 1.0);
}

// A cor para essa luz, calculada uma vez por pixel depois de atravessar a grade.
fn cor_nuvem(luz: f32) -> vec3<f32> {
    var c = mix(vec3<f32>(0.52, 0.66, 0.89), vec3<f32>(1.0, 0.98, 0.95), luz);
    let tarde = mix(vec3<f32>(0.52, 0.30, 0.60), vec3<f32>(1.0, 0.66, 0.62), luz);
    let escura = mix(vec3<f32>(0.07, 0.11, 0.26), vec3<f32>(0.23, 0.32, 0.55), luz);
    c = mix(escura, c, dia());
    c = mix(c, tarde, crepusculo());
    c = mix(c, vec3<f32>(0.30 + 0.25 * luz) * max(dia(), 0.25), frame.rain);
    return lin(c);
}

// Atravessa a grade célula por célula. rgb já multiplicado por a.
fn nuvens_volume(d: vec3<f32>) -> vec4<f32> {
    var passos = 40;
    if qualidade_nuvens == 0u {
        passos = 24;
    }
    if qualidade_nuvens == 2u {
        passos = 64;
    }
    let alcance = f32(passos) * NUVEM_CELULA * 0.8;

    let origem = frame.camera_position + vec3<f32>(vento().x, 0.0, vento().y);
    let dy = select(d.y, 0.0001, abs(d.y) < 0.0001);
    let ta = (NUVEM_BASE - origem.y) / dy;
    let tb = (NUVEM_BASE + NUVEM_DEGRAU * 4.0 - origem.y) / dy;
    var t = max(min(ta, tb), 0.0);
    let fim = max(ta, tb);
    let horizontal = max(length(d.xz), 0.0001);
    if fim <= t || t * horizontal > alcance {
        return vec4<f32>(0.0);
    }

    let dx = select(d.x, 0.0001, abs(d.x) < 0.0001);
    let dz = select(d.z, 0.0001, abs(d.z) < 0.0001);
    let dir = vec2<f32>(dx, dz);
    let inicio = origem.xz + dir * t;
    var celula = floor(inicio / NUVEM_CELULA);
    let avanco = sign(dir);
    let delta = NUVEM_CELULA / abs(dir);
    var prox = vec2<f32>(t) + ((celula + step(vec2<f32>(0.0), dir)) * NUVEM_CELULA - inicio) / dir;
    var lado = vec3<f32>(0.0, -sign(dy), 0.0);

    var luz_soma = 0.0;
    var opaco = 0.0;
    // Topo e face da célula anterior: entre duas nuvens coladas não há face nova.
    var topo_ant = 0.0;
    var face_ant = lado;
    for (var i = 0; i < 64; i++) {
        if i >= passos || t >= fim || opaco > 0.96 || t * horizontal > alcance {
            break;
        }
        let sai = min(min(prox.x, prox.y), fim);
        let massa = nuvem_massa(celula);
        var topo = 0.0;
        if massa > 0.0 {
            let degraus = 1.0 + floor(clamp(massa * 16.0, 0.0, 3.0));
            let ya = (NUVEM_BASE - origem.y) / dy;
            let yb = (NUVEM_BASE + degraus * NUVEM_DEGRAU - origem.y) / dy;
            topo = NUVEM_BASE + degraus * NUVEM_DEGRAU;
            let s0 = max(t, min(ya, yb));
            let s1 = min(sai, max(ya, yb));
            if s1 > s0 {
                var normal = lado;
                if s0 > t + 0.001 {
                    normal = vec3<f32>(0.0, -sign(dy), 0.0);
                } else if origem.y + dy * s0 < topo_ant {
                    normal = face_ant;
                }
                face_ant = normal;
                let altura = clamp((origem.y + dy * s0 - NUVEM_BASE) / (NUVEM_DEGRAU * 4.0), 0.0, 1.0);
                let some = 1.0 - smoothstep(alcance * 0.6, alcance, s0 * horizontal);
                let a = (1.0 - exp(-(s1 - s0) * 0.3)) * some * (1.0 - opaco);
                luz_soma += luz_nuvem(normal, altura) * a;
                opaco += a;
            }
        }
        topo_ant = topo;
        if prox.x < prox.y {
            celula.x += avanco.x;
            t = prox.x;
            prox.x += delta.x;
            lado = vec3<f32>(-avanco.x, 0.0, 0.0);
        } else {
            celula.y += avanco.y;
            t = prox.y;
            prox.y += delta.y;
            lado = vec3<f32>(0.0, 0.0, -avanco.y);
        }
    }
    if opaco <= 0.0 {
        return vec4<f32>(0.0);
    }
    return vec4<f32>(cor_nuvem(luz_soma / opaco) * opaco, opaco);
}

fn sky(input: SkyInput) -> vec4<f32> {
    let d = input.direction;
    var c = gradiente_ceu(d);
    let noite = 1.0 - dia();

    // Brilho em volta do sol.
    let perto = max(dot(d, frame.sun_direction), 0.0);
    c += lin(vec3<f32>(1.0, 0.72, 0.42)) * pow(perto, 24.0) * (0.15 + crepusculo() * 0.55) * (1.0 - frame.rain);

    // Estrelas.
    if frame.sun_direction.y < 0.0 && d.y > 0.0 {
        let celula = floor(d * 140.0);
        let estrela = step(0.996, sorteio(celula)) * (0.5 + 0.5 * sorteio(celula + 7.0));
        c += vec3<f32>(estrela * noite * smoothstep(0.0, 0.25, d.y) * (1.0 - frame.rain));
    }

    // Rastro de avião: um arco fino com o avião na ponta.
    if rastro_aviao && dot(d, vec3<f32>(0.2271, 0.5363, -0.8129)) > 0.9 {
        let fora = abs(dot(d, vec3<f32>(0.4605, -0.7947, -0.3956)));
        let ao_longo = dot(d, vec3<f32>(0.8581, 0.2845, 0.4274));
        let trecho = smoothstep(-0.36, 0.2, ao_longo) * (1.0 - step(0.3622, ao_longo));
        let linha = (1.0 - smoothstep(0.001, 0.004, fora)) * trecho * 0.7;
        let aviao = (1.0 - step(0.006, fora)) * step(0.3702, ao_longo) * (1.0 - step(0.3902, ao_longo));
        c = mix(c, lin(vec3<f32>(0.95, 0.96, 1.0)), max(linha, aviao) * max(dia(), crepusculo()) * (1.0 - frame.rain));
    }

    if !nuvens_mc && nuvens > 0.0 && frame.dimension == 0 {
        let n = nuvens_volume(d);
        // O raio ilumina as nuvens.
        c = c * (1.0 - n.a) + n.rgb * (1.0 + frame.lightning.w * 1.5);
    }

    // Embaixo d'água ou com cegueira, usa a cor do jogo.
    if frame.eye_in != 0u || frame.blindness > 0.0 || frame.darkness > 0.0 {
        c = input.color.rgb;
    }
    return vec4<f32>(c, 1.0);
}
