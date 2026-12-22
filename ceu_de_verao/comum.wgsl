// Funções usadas por todos os estágios. As cores são escritas como na tela e convertidas para linear.
override neblina: f32 = 0.35;
override luz_quente: f32 = 0.8;
override sombras: bool = true;
override tremulacao: f32 = 1.0;
override nuvens: f32 = 0.5;

// Grade das nuvens, em blocos.
const NUVEM_BASE = 160.0;
const NUVEM_CELULA = 16.0;
const NUVEM_DEGRAU = 10.0;

// Quanto a célula passa do limiar: acima de 0 há nuvem. O ruído vem pronto do mapa.
fn limiar_nuvem() -> f32 {
    return 0.80 - nuvens * 0.42 - frame.rain * 0.18;
}

fn nuvem_massa(celula: vec2<f32>) -> f32 {
    return textureLoad(mapa_nuvens, vec2<i32>(celula) & vec2<i32>(255), 0).r - limiar_nuvem();
}

// A mesma nuvem, com borda suave, para a sombra no chão.
fn nuvem_massa_suave(celula: vec2<f32>) -> f32 {
    return textureSampleLevel(mapa_nuvens, mapa_nuvens_sampler, celula / 256.0, 0.0).r - limiar_nuvem();
}

// O vento: as nuvens andam 1,5 bloco por segundo.
fn vento() -> vec2<f32> {
    return vec2<f32>(frame.time * 1.5, 0.0);
}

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
    let ceu_aberto = frame.dimension == 0 && frame.eye_in == 0u;
    var f = vanilla_fog(pos);
    if ceu_aberto {
        let ar = smoothstep(24.0, max(frame.render_distance, 64.0), length(pos)) * neblina * 0.6 * luz_ceu;
        f = max(f, ar);
    }
    // Perto da câmera não há névoa: pula a conta do céu.
    if f <= 0.002 {
        return cor;
    }
    var alvo = frame.fog_color;
    if ceu_aberto {
        let dir = pos / max(length(pos), 0.001);
        alvo = gradiente_ceu(vec3<f32>(dir.x, max(dir.y, 0.0), dir.z));
    }
    return mix(cor, alvo, f);
}

// Sol (ou lua) quente de um lado, sombra azul do outro. `tocha_cor` vem das luzes ao redor.
fn tom_da_luz(normal: vec3<f32>, luz: vec2<f32>, sol: f32, tocha_cor: vec3<f32>) -> vec3<f32> {
    let exposto = smoothstep(0.55, 0.95, luz.y);
    var tom = vec3<f32>(1.0);
    if frame.dimension == 0 {
        let de_frente = smoothstep(-0.05, 0.55, dot(normal, frame.light_direction)) * sol;
        let sol_dia = mix(vec3<f32>(1.22, 1.08, 0.86), vec3<f32>(1.55, 0.88, 0.55), crepusculo());
        let sombra_dia = mix(vec3<f32>(0.70, 0.80, 1.08), vec3<f32>(0.66, 0.55, 0.98), crepusculo());
        let luar = mix(vec3<f32>(0.62, 0.74, 1.15), vec3<f32>(0.85, 0.98, 1.35), de_frente);
        tom = mix(luar, mix(sombra_dia, sol_dia, de_frente), max(dia(), crepusculo()));
        tom = mix(vec3<f32>(1.0), tom, exposto * (1.0 - frame.rain * 0.8));
    }
    // A cor da fonte de luz por perto (tocha laranja, fogo das almas azul...).
    let tocha = luz.x * luz.x * (1.0 - exposto * dia());
    tom = mix(tom, tocha_cor, tocha);
    return mix(vec3<f32>(1.0), tom, luz_quente);
}

// Cor da luz de bloco ao redor: laranja se nenhuma fonte conhecida alcança.
fn cor_tocha(fonte: vec4<f32>, pos: vec3<f32>) -> vec3<f32> {
    let forte = fonte.rgb / max(max(fonte.r, max(fonte.g, fonte.b)), 0.001);
    let cor = mix(vec3<f32>(1.35, 0.96, 0.62), forte * 1.45 + 0.12, clamp(fonte.a * 1.5, 0.0, 1.0));
    // Tremulação suave de chama.
    let mundo = pos + frame.camera_position;
    let t = frame.time;
    let chama = sin(t * 9.0 + mundo.x * 0.7) * sin(t * 5.3 + mundo.z * 0.9 + mundo.y);
    return cor * (1.0 + chama * 0.07 * tremulacao);
}

// Clarão do raio mais próximo.
fn clarao(pos: vec3<f32>) -> vec3<f32> {
    if frame.lightning.w == 0.0 {
        return vec3<f32>(0.0);
    }
    let perto = 1.0 - clamp(length(pos - frame.lightning.xyz) / 64.0, 0.0, 1.0);
    return vec3<f32>(0.6, 0.7, 1.0) * perto * perto * 2.0;
}

// Luz indireta: o céu azula o que está na sombra, o chão ao sol devolve um tom quente.
fn luz_indireta(normal: vec3<f32>, luz: vec2<f32>, sol: f32) -> vec3<f32> {
    if frame.dimension != 0 {
        return vec3<f32>(1.0);
    }
    let fora = smoothstep(0.4, 0.95, luz.y) * dia() * (1.0 - frame.rain) * luz_quente;
    let ceu = max(normal.y, 0.0) * (1.0 - sol);
    let chao = (1.0 - max(normal.y, 0.0)) * (1.0 - max(dot(normal, frame.light_direction), 0.0));
    let quente = mix(vec3<f32>(1.20, 1.07, 0.84), vec3<f32>(1.25, 0.92, 0.80), crepusculo());
    var tom = mix(vec3<f32>(1.0), vec3<f32>(0.90, 0.98, 1.15), ceu * fora);
    tom *= mix(vec3<f32>(1.0), quente, chao * fora * 0.7);
    return tom;
}

// Lê a cor das luzes ao redor apenas onde chega luz de bloco.
const TOCHA_PADRAO = vec3<f32>(1.35, 0.96, 0.62);
