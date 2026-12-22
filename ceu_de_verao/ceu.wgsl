// Céu, nuvens pintadas, rastro de avião e estrelas. Desenhado em metade da resolução.
override nuvens: f32 = 0.55;
override nuvens_pixel: bool = true;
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

// Densidade de cúmulos: grandes perto do horizonte, céu limpo no alto.
fn massa(d: vec3<f32>) -> f32 {
    let p = d * vec3<f32>(2.6, 4.2, 2.6) + vec3<f32>(frame.time * 0.006, 0.0, 0.0);
    let n = ruido(p) * 0.6 + ruido(p * 2.6) * 0.27 + ruido(p * 6.7) * 0.13;
    let faixa = smoothstep(-0.02, 0.05, d.y) * (1.0 - smoothstep(0.14, 0.56, d.y));
    return n + faixa * 0.36 - 0.32 + (nuvens - 0.55) * 0.4 + frame.rain * 0.15;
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

    if !nuvens_mc && nuvens > 0.0 && d.y > -0.02 && d.y < 0.6 {
        var v = d;
        if nuvens_pixel {
            v = normalize((floor(d * 110.0) + 0.5) / 110.0);
        }
        let m = massa(v);
        let cobre = smoothstep(0.50, select(0.57, 0.52, nuvens_pixel), m);
        if cobre > 0.0 {
            // Uma segunda leitura um pouco acima diz se é topo (claro) ou base (azulada).
            let topo = clamp((m - massa(normalize(v + vec3<f32>(0.0, 0.07, 0.0)))) * 7.0 + 0.35, 0.0, 1.0);
            var luz = mix(vec3<f32>(0.55, 0.70, 0.91), vec3<f32>(0.99, 0.98, 0.96), smoothstep(0.15, 0.65, topo));
            let tarde = mix(vec3<f32>(0.56, 0.32, 0.60), vec3<f32>(1.0, 0.62, 0.62), smoothstep(0.15, 0.65, topo));
            let escura = mix(vec3<f32>(0.07, 0.12, 0.28), vec3<f32>(0.20, 0.29, 0.50), topo);
            luz = mix(escura, luz, dia());
            luz = mix(luz, tarde, crepusculo());
            luz = mix(luz, vec3<f32>(0.42, 0.45, 0.50) * max(dia(), 0.25), frame.rain);
            c = mix(c, lin(luz), cobre * smoothstep(-0.02, 0.04, d.y));
        }
    }

    // Embaixo d'água ou com cegueira, usa a cor do jogo.
    if frame.eye_in != 0u || frame.blindness > 0.0 || frame.darkness > 0.0 {
        c = input.color.rgb;
    }
    return vec4<f32>(c, 1.0);
}
