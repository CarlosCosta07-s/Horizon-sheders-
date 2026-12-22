// Funções usadas por todos os estágios. As cores são escritas como na tela e convertidas para linear.
override neblina: f32 = 0.35;
override luz_quente: f32 = 0.8;
override sombras: bool = false;

fn lin(c: vec3<f32>) -> vec3<f32> {
    return pow(c, vec3<f32>(2.2));
}

// 1 de dia, 0 de noite.
fn dia() -> f32 {
    return smoothstep(-0.12, 0.2, frame.sun_direction.y);
}

// 1 com o sol perto do horizonte.
fn crepusculo() -> f32 {
    let h = frame.sun_direction.y / 0.24;
    return exp(-h * h);
}

// Degradê do céu sem nuvens. Também serve para a névoa e o reflexo da água.
fn gradiente_ceu(d: vec3<f32>) -> vec3<f32> {
    let alto = sqrt(clamp(d.y, 0.0, 1.0));
    let ceu_dia = mix(vec3<f32>(0.62, 0.79, 0.95), vec3<f32>(0.18, 0.40, 0.71), smoothstep(0.0, 0.75, alto));
    let ceu_noite = mix(vec3<f32>(0.10, 0.22, 0.45), vec3<f32>(0.02, 0.05, 0.17), alto);
    var c = mix(ceu_noite, ceu_dia, dia());

    // Pôr do sol: laranja embaixo, rosa no meio, roxo em cima.
    let lado = dot(normalize(d.xz + vec2<f32>(0.0001, 0.0)), normalize(frame.sun_direction.xz + vec2<f32>(0.0001, 0.0))) * 0.5 + 0.5;
    let baixo = mix(vec3<f32>(0.80, 0.50, 0.72), vec3<f32>(1.0, 0.60, 0.26), lado * lado);
    var tarde = mix(baixo, vec3<f32>(0.93, 0.50, 0.66), smoothstep(0.08, 0.42, alto));
    tarde = mix(tarde, vec3<f32>(0.47, 0.37, 0.72), smoothstep(0.35, 0.75, alto));
    tarde = mix(tarde, vec3<f32>(0.24, 0.24, 0.55), smoothstep(0.7, 1.0, alto));
    c = mix(c, tarde, crepusculo());

    // Chuva deixa tudo cinza.
    let cinza = dot(c, vec3<f32>(0.3, 0.55, 0.15));
    c = mix(c, vec3<f32>(cinza * 0.8), frame.rain * 0.8);
    return lin(c);
}

// Névoa: a do jogo, mais um leve ar azulado ao longe.
fn aplicar_neblina(cor: vec3<f32>, pos: vec3<f32>, luz_ceu: f32) -> vec3<f32> {
    var alvo = frame.fog_color;
    var f = vanilla_fog(pos);
    if frame.dimension == 0 && frame.eye_in == 0u {
        let dist = length(pos);
        let dir = pos / max(dist, 0.001);
        alvo = gradiente_ceu(vec3<f32>(dir.x, max(dir.y, 0.0), dir.z));
        let ar = smoothstep(24.0, max(frame.render_distance, 64.0), dist) * neblina * 0.6 * luz_ceu;
        f = max(f, ar);
    }
    return mix(cor, alvo, f);
}

// Sol (ou lua) quente de um lado, sombra azul do outro. Sem mapa de sombras quando a opção está desligada.
fn tom_da_luz(normal: vec3<f32>, luz: vec2<f32>, sol: f32) -> vec3<f32> {
    if frame.dimension != 0 {
        return vec3<f32>(1.0);
    }
    let exposto = smoothstep(0.55, 0.95, luz.y);
    let de_frente = smoothstep(-0.05, 0.55, dot(normal, frame.light_direction)) * sol;

    let sol_dia = mix(vec3<f32>(1.22, 1.08, 0.86), vec3<f32>(1.55, 0.88, 0.55), crepusculo());
    let sombra_dia = mix(vec3<f32>(0.70, 0.80, 1.08), vec3<f32>(0.66, 0.55, 0.98), crepusculo());
    let luar = mix(vec3<f32>(0.62, 0.74, 1.15), vec3<f32>(0.85, 0.98, 1.35), de_frente);
    var tom = mix(luar, mix(sombra_dia, sol_dia, de_frente), max(dia(), crepusculo()));
    tom = mix(vec3<f32>(1.0), tom, exposto * (1.0 - frame.rain * 0.8));

    // Tochas e lâmpadas: laranja onde o sol não chega.
    let tocha = luz.x * luz.x * (1.0 - exposto * dia());
    tom = mix(tom, vec3<f32>(1.35, 0.96, 0.62), tocha);
    return mix(vec3<f32>(1.0), tom, luz_quente);
}
