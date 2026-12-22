// Céu, nuvens pintadas, rastro de avião e estrelas. Desenhado em metade da resolução.
override qualidade_nuvens: u32 = 1u;
override rastro_aviao: bool = true;
override linhas_constelacoes: bool = true;
override chuva_meteoros: bool = true;
override chance_meteoros: i32 = 12;
override meteoros_sempre: bool = false;
override riscos_vento: f32 = 1.0;
override raios_sol: f32 = 0.5;
override aurora: bool = true;

fn sorteio(p: vec3<f32>) -> f32 {
    var q = fract(p * 0.1031);
    q += dot(q, q.zyx + 31.32);
    return fract((q.x + q.y) * q.z);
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
    if perfil == 0u {
        passos = 24;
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
                // Uma nuvem vizinha do lado do sol faz sombra nesta.
                let tapa = nuvem_massa(celula + sign(frame.light_direction.xz));
                luz_soma += luz_nuvem(normal, altura) * (1.0 - 0.22 * step(0.02, tapa)) * a;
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

override sol_e_lua: f32 = 1.0;
override passaros: bool = true;
override arco_iris: bool = true;

// Posição do ponto do céu vista de frente para o astro, em tamanhos do disco.
fn plano_do_astro(d: vec3<f32>, s: vec3<f32>, tam: f32) -> vec2<f32> {
    let a1 = normalize(cross(s, vec3<f32>(0.0, 0.0, 1.0)));
    let a2 = cross(s, a1);
    return vec2<f32>(dot(d, a1), dot(d, a2)) / tam;
}

// Sol quadrado, com miolo quente e coroa que respira muito de leve.
fn astro_sol(c: vec3<f32>, d: vec3<f32>) -> vec3<f32> {
    let s = frame.sun_direction;
    if dot(d, s) < 0.90 || s.y < -0.12 {
        return c;
    }
    var q = plano_do_astro(d, s, 0.052 * sol_e_lua);
    // Perto do horizonte o ar achata o disco.
    let baixo = 1.0 - smoothstep(0.02, 0.30, s.y);
    q.y *= 1.0 + 0.16 * baixo;
    let caixa = max(abs(q.x), abs(q.y));
    let raio = length(q);
    let alto = smoothstep(0.02, 0.45, s.y);
    let borda_cor = mix(vec3<f32>(1.0, 0.36, 0.12), vec3<f32>(1.0, 0.88, 0.52), alto);
    let miolo_cor = mix(vec3<f32>(1.0, 0.72, 0.36), vec3<f32>(1.0, 0.99, 0.92), alto);
    let limpo = (1.0 - frame.rain * 0.92) * smoothstep(-0.03, 0.02, d.y);
    let respira = 1.0 + 0.03 * sin(frame.time * 0.7);
    var g = c + lin(borda_cor) * exp(-raio * 1.15 / respira) * 0.55 * limpo;
    let disco = 1.0 - smoothstep(0.90, 1.04, caixa);
    let miolo = 1.0 - smoothstep(0.40, 0.95, caixa);
    g = mix(g, lin(mix(borda_cor, miolo_cor, miolo)) * (1.15 + 0.45 * miolo), disco * limpo);
    return g;
}

// Lua com crateras em pixels, fases de verdade e a parte escura levemente visível.
fn astro_lua(c: vec3<f32>, d: vec3<f32>) -> vec3<f32> {
    let s = frame.moon_direction;
    if dot(d, s) < 0.90 || s.y < -0.10 {
        return c;
    }
    let q = plano_do_astro(d, s, 0.043 * sol_e_lua);
    let limpo = (1.0 - frame.rain * 0.92) * smoothstep(-0.03, 0.03, d.y);
    let noite = 1.0 - dia() * 0.55;
    // 0 cheia, 4 nova.
    let fase = f32(frame.moon_phase);
    let cheia = 0.5 + 0.5 * cos(fase * 0.7853982);
    var g = c + lin(vec3<f32>(0.52, 0.66, 1.0)) * exp(-length(q) * 1.3) * (0.08 + 0.22 * cheia) * noite * limpo;
    let caixa = max(abs(q.x), abs(q.y));
    if caixa > 1.05 {
        return g;
    }
    let px = floor((q * 0.5 + 0.5) * 8.0);
    let h = sorteio(vec3<f32>(px, 4.0));
    let mar_lunar = sorteio(vec3<f32>(floor(px / 3.0), 11.0));
    var tom = vec3<f32>(0.92, 0.94, 1.0) - 0.10 * step(0.55, mar_lunar) - 0.10 * step(0.80, h);
    // Terminador: curvo, anda de um lado ao outro conforme a fase.
    let meio = sqrt(max(1.0 - q.y * q.y, 0.0));
    let t = cos(fase * 0.7853982) * meio;
    let lado = select(-q.x, q.x, frame.moon_phase > 4u);
    var luz = smoothstep(-0.12, 0.12, lado + t);
    if frame.moon_phase == 0u {
        luz = 1.0;
    }
    if frame.moon_phase == 4u {
        luz = 0.0;
    }
    let disco = 1.0 - smoothstep(0.92, 1.04, caixa);
    let face = mix(c + lin(tom) * 0.035, lin(tom) * (0.75 + 0.35 * noite), luz);
    return mix(g, face, disco * limpo);
}

// Bandos de pássaros ao longe, de dia.
fn bando(d: vec3<f32>) -> f32 {
    let az = atan2(d.z, d.x) / 6.2831853;
    var soma = 0.0;
    for (var i = 0; i < 2; i++) {
        let k = f32(i);
        let centro = fract(frame.time * (0.0041 + 0.0017 * k) + 0.43 * k + f32(frame.day_count % 16u) * 0.137);
        var du = (fract(az - centro + 0.5) - 0.5) * 6.2831853;
        let alt = d.y - (0.22 + 0.13 * k + 0.02 * sin(frame.time * 0.11 + k * 3.0));
        if abs(du) > 0.12 || abs(alt) > 0.06 {
            continue;
        }
        for (var j = 0; j < 5; j++) {
            let n = f32(j) - 2.0;
            let p = vec2<f32>(du - n * 0.022 - 0.004 * sin(k + n * 5.0), alt + abs(n) * 0.008 - 0.004 * sin(frame.time * 0.7 + n));
            let asa = sin(frame.time * 5.0 + n * 1.7 + k) * 0.45;
            let y = p.y - abs(p.x) * asa;
            soma = max(soma, (1.0 - smoothstep(0.0009, 0.0024, abs(y))) * (1.0 - smoothstep(0.006, 0.009, abs(p.x))));
        }
    }
    return soma;
}

// Arco-íris do lado oposto ao sol, enquanto o chão ainda está molhado.
fn arco(d: vec3<f32>) -> vec3<f32> {
    let quando = smoothstep(0.15, 0.7, frame.wetness) * (1.0 - smoothstep(0.0, 0.45, frame.rain)) * dia() * (1.0 - smoothstep(0.45, 0.65, frame.sun_direction.y));
    if quando <= 0.0 || d.y < 0.0 {
        return vec3<f32>(0.0);
    }
    let x = (dot(d, -frame.sun_direction) - 0.743) / 0.033;
    if x < -0.6 || x > 0.6 {
        return vec3<f32>(0.0);
    }
    let h = 0.5 - x;
    let cor = clamp(vec3<f32>(1.6 - abs(h * 4.0 - 0.6) , 1.5 - abs(h * 4.0 - 2.0), 1.6 - abs(h * 4.0 - 3.4)), vec3<f32>(0.0), vec3<f32>(1.0));
    return lin(cor) * (1.0 - smoothstep(0.35, 0.6, abs(x))) * quando * 0.28 * smoothstep(0.0, 0.1, d.y);
}

fn sky(input: SkyInput) -> vec4<f32> {
    clima_ceu = bioma[0];
    clima_nevoa = bioma[1];
    clima_extra = bioma[2];
    let d = input.direction;
    var c = gradiente_ceu(d);

    // Bem abaixo do horizonte o terreno cobre tudo: só o degradê, sem o resto das contas.
    if d.y < -0.12 && frame.camera_position.y < NUVEM_BASE && frame.eye_in == 0u && frame.blindness <= 0.0 && frame.darkness <= 0.0 {
        // O brilho do sol continua aqui, para não aparecer uma emenda no horizonte.
        c += lin(vec3<f32>(1.0, 0.72, 0.42)) * pow(max(dot(d, frame.sun_direction), 0.0), 24.0) * (0.15 + crepusculo() * 0.55) * (1.0 - frame.rain);
        return vec4<f32>(tingir(c, clima_nevoa.rgb, clima_nevoa.a * nevoa_bioma), 1.0);
    }

    // As nuvens vêm primeiro: o que ficar atrás delas nem é calculado.
    var n = vec4<f32>(0.0);
    if nuvens > 0.0 && frame.dimension == 0 {
        n = nuvens_volume(d);
    }
    let aberto = n.a < 0.9;

    // Brilho em volta do sol.
    let perto = max(dot(d, frame.sun_direction), 0.0);
    c += lin(vec3<f32>(1.0, 0.72, 0.42)) * pow(perto, 24.0) * (0.15 + crepusculo() * 0.55) * (1.0 - frame.rain);

    // Raios saindo do sol. O terreno esconde o céu, então eles passam por trás dele.
    if raios_sol > 0.0 && frame.dimension == 0 && perto > 0.6 {
        let s = frame.sun_direction;
        let a1 = normalize(cross(s, vec3<f32>(0.0, 0.0, 1.0)));
        let a2 = cross(s, a1);
        let ang = atan2(dot(d, a2), dot(d, a1));
        let feixe = smoothstep(-0.2, 1.0, sin(ang * 9.0 + frame.time * 0.08) * 0.6 + sin(ang * 5.0 - frame.time * 0.05) * 0.4);
        c += lin(vec3<f32>(1.0, 0.82, 0.55)) * feixe * pow(perto, 18.0) * (0.03 + 0.10 * crepusculo()) * raios_sol * (1.0 - frame.rain) * smoothstep(-0.05, 0.1, s.y);
    }

    // Estrelas, via láctea e meteoros.
    let escuro = smoothstep(0.02, -0.2, frame.sun_direction.y) * (1.0 - frame.rain);
    if aberto && escuro > 0.0 && d.y > 0.0 {
        var brilho = estrelas(d);
        if chuva_meteoros && perfil > 0u {
            brilho += meteoros(d);
        }
        c += brilho * escuro * smoothstep(0.0, 0.18, d.y);
        if aurora && clima_extra.x > 0.01 {
            c += aurora_boreal(d) * escuro * clima_extra.x * atmosfera;
        }
    }

    // Rastro de avião: um arco fino com o avião na ponta.
    if rastro_aviao && aberto && dot(d, vec3<f32>(0.2271, 0.5363, -0.8129)) > 0.9 {
        let fora = abs(dot(d, vec3<f32>(0.4605, -0.7947, -0.3956)));
        let ao_longo = dot(d, vec3<f32>(0.8581, 0.2845, 0.4274));
        let trecho = smoothstep(-0.36, 0.2, ao_longo) * (1.0 - step(0.3622, ao_longo));
        let linha = (1.0 - smoothstep(0.001, 0.004, fora)) * trecho * 0.3;
        let aviao = (1.0 - step(0.006, fora)) * step(0.3702, ao_longo) * (1.0 - step(0.3902, ao_longo));
        c = mix(c, lin(vec3<f32>(0.95, 0.96, 1.0)), max(linha, aviao) * max(dia(), crepusculo()) * (1.0 - frame.rain));
    }

    // Véu alto e fino, que pega a cor do amanhecer e do entardecer.
    if perfil > 0u && aberto && nuvens > 0.0 && frame.dimension == 0 && d.y > 0.06 {
        let uv = d.xz / (d.y + 0.15) * vec2<f32>(0.05, 0.17) + vec2<f32>(frame.time * 0.0007, 0.0);
        let fio = textureSampleLevel(mapa_nuvens, mapa_nuvens_sampler, uv, 0.0).r;
        var tom = mix(vec3<f32>(0.96, 0.97, 1.0), vec3<f32>(1.0, 0.62, 0.62), crepusculo());
        tom = lin(tom) * max(dia(), 0.10);
        c = mix(c, tom, smoothstep(0.55, 0.90, fio) * smoothstep(0.06, 0.30, d.y) * 0.28 * (1.0 - frame.rain));
    }

    // Faixa rosada no lado oposto ao sol, e halo em volta da lua.
    if frame.dimension == 0 {
        let oposto = max(-dot(d.xz, normalize(frame.sun_direction.xz + vec2<f32>(0.0001, 0.0))), 0.0);
        let altura = (d.y - 0.12) * 9.0;
        c += lin(vec3<f32>(0.90, 0.45, 0.60)) * exp(-altura * altura) * oposto * crepusculo() * 0.22 * (1.0 - frame.rain);
    }

    if arco_iris {
        c += arco(d);
    }
    if aberto {
        c = astro_sol(c, d);
        c = astro_lua(c, d);
    }

    if nuvens > 0.0 && frame.dimension == 0 {
        // O raio ilumina as nuvens.
        c = c * (1.0 - n.a) + n.rgb * (1.0 + frame.lightning.w * 1.5);
        // Borda prateada contra o sol.
        c += lin(vec3<f32>(1.0, 0.85, 0.62)) * pow(perto, 10.0) * n.a * (1.0 - n.a) * 1.4 * max(dia(), crepusculo()) * (1.0 - frame.rain);
    }

    if passaros && perfil > 0u && aberto && d.y > 0.1 && d.y < 0.45 && frame.rain < 0.2 && dia() > 0.1 {
        c = mix(c, lin(vec3<f32>(0.12, 0.13, 0.22)), bando(d) * dia() * 0.75);
    }

    if perfil > 0u && riscos_vento > 0.0 && frame.dimension == 0 && d.y > 0.02 && d.y < 0.34 {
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
