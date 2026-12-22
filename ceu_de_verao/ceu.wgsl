// Céu, nuvens pintadas, rastro de avião e estrelas. Desenhado em metade da resolução.
override qualidade_nuvens: u32 = 1u;
override nuvens_mc: bool = false;
override rastro_aviao: bool = true;
override linhas_constelacoes: bool = true;
override chuva_meteoros: bool = true;
override chance_meteoros: i32 = 12;
override meteoros_sempre: bool = false;
override riscos_vento: f32 = 1.0;
override aurora: bool = true;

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
    let poente = mix(vec3<f32>(0.52, 0.30, 0.60), vec3<f32>(1.0, 0.64, 0.56), luz);
    let nascente = mix(vec3<f32>(0.58, 0.48, 0.72), vec3<f32>(1.0, 0.82, 0.74), luz);
    let tarde = mix(poente, nascente, amanhecer());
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

// Onde a direção cai no mapa de estrelas (projeção octaédrica).
fn oct(d: vec3<f32>) -> vec2<f32> {
    let p = d / (abs(d.x) + abs(d.y) + abs(d.z));
    var uv = p.xz;
    if p.y < 0.0 {
        uv = (vec2<f32>(1.0) - abs(p.zx)) * select(vec2<f32>(-1.0), vec2<f32>(1.0), p.xz >= vec2<f32>(0.0));
    }
    return uv * 0.5 + 0.5;
}

// O céu gira em torno de um polo, uma volta por dia e um pouco mais a cada noite.
fn estrelas(d: vec3<f32>) -> vec3<f32> {
    let eixo = vec3<f32>(0.0, 0.5534, -0.8329);
    let ang = 6.2831853 * (frame.day_time + f32(frame.day_count % 8u) / 8.0);
    let q = d * cos(ang) + cross(eixo, d) * sin(ang) + eixo * dot(eixo, d) * (1.0 - cos(ang));
    let texel = vec2<i32>(clamp(oct(q) * 1024.0, vec2<f32>(0.0), vec2<f32>(1023.0)));
    let t = textureLoad(mapa_estrelas, texel, 0);
    var cor = vec3<f32>(0.0);
    if t.r > 0.0 {
        var tom = mix(vec3<f32>(1.0, 0.72, 0.48), vec3<f32>(1.0), clamp(t.g * 2.0, 0.0, 1.0));
        tom = mix(tom, vec3<f32>(0.62, 0.76, 1.0), clamp(t.g * 2.0 - 1.0, 0.0, 1.0));
        let pisca = 0.82 + 0.18 * sin(frame.time * (2.0 + t.g * 3.0) + f32(texel.x * 7 + texel.y * 13));
        cor = lin(tom) * t.r * t.r * pisca * 1.6;
    }
    cor += lin(vec3<f32>(0.55, 0.58, 0.85)) * t.a * t.a * 0.28;
    if linhas_constelacoes {
        cor += lin(vec3<f32>(0.45, 0.65, 1.0)) * t.b * 0.10;
    }
    return cor;
}

// Um meteoro: risco que sai do radiante, acende e apaga.
fn meteoro(d: vec3<f32>, vaga: f32, periodo: f32, radiante: vec3<f32>) -> f32 {
    let tempo = frame.time / periodo + vaga * 0.618;
    let n = floor(tempo);
    let f = fract(tempo) * periodo / 0.9;
    if f >= 1.0 {
        return 0.0;
    }
    let s = vec3<f32>(n, vaga, f32(frame.day_count % 64u));
    let inicio = normalize(vec3<f32>(sorteio(s) * 2.0 - 1.0, 0.25 + sorteio(s + 3.1) * 0.75, sorteio(s + 7.7) * 2.0 - 1.0));
    if dot(d, inicio) < 0.7 {
        return 0.0;
    }
    let rumo = normalize(inicio * dot(inicio, radiante) - radiante);
    let vida = sin(f * 3.14159);
    let tamanho = 0.04 + 0.16 * vida;
    let cauda = inicio + rumo * (f * 0.45 - tamanho);
    let ao_longo = clamp(dot(d - cauda, rumo), 0.0, tamanho);
    let longe = length(d - normalize(cauda + rumo * ao_longo));
    return (1.0 - smoothstep(0.0015, 0.005, longe)) * (ao_longo / tamanho) * vida;
}

fn meteoros(d: vec3<f32>) -> vec3<f32> {
    let dia_n = vec3<f32>(f32(frame.day_count % 4096u), 17.0, 5.0);
    let radiante = normalize(vec3<f32>(sorteio(dia_n) - 0.5, 0.8, sorteio(dia_n + 2.0) - 0.5));
    var luz = 0.0;
    // Noite de chuva de meteoros: cerca de 1 em cada `chance_meteoros`.
    if meteoros_sempre || sorteio(dia_n + 9.0) * f32(chance_meteoros) < 1.0 {
        for (var i = 0; i < 10; i++) {
            luz += meteoro(d, f32(i), 1.6 + f32(i) * 0.23, radiante);
        }
    } else {
        // Nas outras noites, uma estrela cadente de vez em quando.
        luz = meteoro(d, 20.0, 41.0, radiante);
    }
    return lin(vec3<f32>(0.85, 0.93, 1.0)) * luz * 2.5;
}

// Fiapos de vento passando perto do horizonte.
fn fiapos(d: vec3<f32>) -> f32 {
    let linha = floor(d.y * 55.0);
    let s = sorteio(vec3<f32>(linha, 3.0, 9.0));
    if s < 0.6 {
        return 0.0;
    }
    let u = fract(atan2(d.z, d.x) * 0.95 - frame.time * (0.05 + s * 0.06) + s * 9.0);
    let trecho = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.12, 0.3, u));
    let fino = 1.0 - smoothstep(0.08, 0.35, abs(fract(d.y * 55.0 + sin(u * 18.0) * 0.25) - 0.5));
    return trecho * fino * smoothstep(0.02, 0.08, d.y) * (1.0 - smoothstep(0.2, 0.34, d.y));
}

// Aurora: cortinas verdes e roxas nas noites geladas.
fn aurora_boreal(d: vec3<f32>) -> vec3<f32> {
    let u = d.x / (d.y + 0.35);
    let t = frame.time * 0.06;
    let dobra = sin(u * 2.3 + t * 2.0) * 0.6 + sin(u * 5.1 - t * 3.0) * 0.25;
    let faixa = d.z / (d.y + 0.35) + dobra * 0.35;
    let cortina = exp(-faixa * faixa * 5.0);
    let raios = 0.6 + 0.4 * sin(u * 23.0 + dobra * 6.0 + t * 7.0);
    let cor = mix(vec3<f32>(0.20, 0.95, 0.55), vec3<f32>(0.62, 0.35, 0.95), smoothstep(0.3, 0.75, d.y));
    return lin(cor) * cortina * raios * smoothstep(0.08, 0.3, d.y) * (1.0 - smoothstep(0.7, 0.95, d.y)) * 0.8;
}

fn sky(input: SkyInput) -> vec4<f32> {
    clima_ceu = bioma[0];
    clima_nevoa = bioma[1];
    clima_extra = bioma[2];
    let d = input.direction;
    var c = gradiente_ceu(d);
    let noite = 1.0 - dia();

    // Brilho em volta do sol.
    let perto = max(dot(d, frame.sun_direction), 0.0);
    c += lin(vec3<f32>(1.0, 0.72, 0.42)) * pow(perto, 24.0) * (0.15 + crepusculo() * 0.55) * (1.0 - frame.rain);

    // Estrelas, via láctea e meteoros.
    let escuro = smoothstep(0.02, -0.2, frame.sun_direction.y) * (1.0 - frame.rain);
    if escuro > 0.0 && d.y > 0.0 {
        var brilho = estrelas(d);
        if chuva_meteoros {
            brilho += meteoros(d);
        }
        c += brilho * escuro * smoothstep(0.0, 0.18, d.y);
        if aurora && clima_extra.x > 0.01 {
            c += aurora_boreal(d) * escuro * clima_extra.x * atmosfera;
        }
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

    if riscos_vento > 0.0 && frame.dimension == 0 && d.y > 0.02 && d.y < 0.34 {
        let f = fiapos(d) * riscos_vento * (0.16 + 0.12 * frame.rain);
        c = mix(c, lin(vec3<f32>(0.95, 0.97, 1.0)) * max(dia(), 0.15), f);
    }

    // A névoa do bioma também cobre o horizonte.
    if frame.dimension == 0 {
        let baixo = 1.0 - smoothstep(0.0, 0.3, d.y);
        let cedo = manha() * clima_extra.w;
        c = tingir(c, clima_nevoa.rgb, clima_nevoa.a * baixo * nevoa_bioma);
        c = mix(c, lin(vec3<f32>(0.95, 0.87, 0.82)), cedo * baixo * 0.5 * min(nevoa_bioma, 1.0));
    }

    // Embaixo d'água ou com cegueira, usa a cor do jogo.
    if frame.eye_in != 0u || frame.blindness > 0.0 || frame.darkness > 0.0 {
        c = input.color.rgb;
    }
    return vec4<f32>(c, 1.0);
}
