// Funções usadas por todos os estágios. As cores são escritas como na tela e convertidas para linear.
// Desempenho: 0 leve, 1 equilibrado, 2 bonito. Cada efeito caro olha este valor.
override perfil: u32 = 1u;
override neblina: f32 = 0.35;
override luz_quente: f32 = 0.8;
override sombras: bool = true;
override tremulacao: f32 = 1.0;
override nuvens: f32 = 0.5;

// Grade das nuvens, em blocos.
const NUVEM_BASE = 160.0;
const NUVEM_CELULA = 12.0;
const NUVEM_DEGRAU = 8.0;

// Quanto a célula passa do limiar: acima de 0 há nuvem. O ruído vem pronto do mapa.
// Cada dia tem seu tempo: uns mais limpos, outros mais carregados.
fn limiar_nuvem() -> f32 {
    let x = f32(frame.day_count % 512u) + frame.day_time;
    let humor = 0.065 * sin(x * 2.3) + 0.035 * sin(x * 5.7 + 1.0);
    return 0.80 - nuvens * 0.42 - frame.rain * 0.18 + humor;
}

// As nuvens se formam e se desfazem devagar enquanto andam.
fn evolui(celula: vec2<f32>) -> f32 {
    return 0.055 * sin(celula.x * 0.21 + frame.time * 0.045) * sin(celula.y * 0.17 - frame.time * 0.033);
}

fn nuvem_massa(celula: vec2<f32>) -> f32 {
    return textureLoad(mapa_nuvens, vec2<i32>(celula) & vec2<i32>(255), 0).r - limiar_nuvem() + evolui(celula);
}

// A mesma nuvem, com borda suave, para a sombra no chão.
fn nuvem_massa_suave(celula: vec2<f32>) -> f32 {
    return textureSampleLevel(mapa_nuvens, mapa_nuvens_sampler, celula / 256.0, 0.0).r - limiar_nuvem() + evolui(floor(celula));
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

// Clima do bioma: cada estágio copia do buffer antes de desenhar. Zero é neutro.
override atmosfera: f32 = 1.0;
var<private> clima_ceu: vec4<f32>;
var<private> clima_nevoa: vec4<f32>;
var<private> clima_extra: vec4<f32>;
override nevoa_bioma: f32 = 1.0;

// 1 logo depois do amanhecer: a névoa da manhã.
fn manha() -> f32 {
    return amanhecer() * (1.0 - smoothstep(0.08, 0.42, frame.sun_direction.y)) * smoothstep(-0.15, 0.0, frame.sun_direction.y);
}

// Muda o matiz sem mudar a claridade, para valer de dia e de noite.
fn tingir(c: vec3<f32>, tom: vec3<f32>, forca: f32) -> vec3<f32> {
    let pesos = vec3<f32>(0.2126, 0.7152, 0.0722);
    let alvo = lin(tom);
    return mix(c, alvo * (dot(c, pesos) / max(dot(alvo, pesos), 0.05)), clamp(forca * atmosfera, 0.0, 1.0));
}

// 1 ao amanhecer, 0 ao entardecer.
fn amanhecer() -> f32 {
    return smoothstep(-0.35, 0.35, cos(frame.day_time * 6.2831853));
}

// Degradê do céu sem nuvens, hora a hora: noite, hora azul, nascer ou pôr do sol, hora dourada,
// manhã e meio-dia. Também serve para a névoa e o reflexo da água.
fn gradiente_ceu(d: vec3<f32>) -> vec3<f32> {
    let h = frame.sun_direction.y;
    let m = amanhecer();
    // Noite.
    var base = vec3<f32>(0.06, 0.11, 0.24);
    var meio = vec3<f32>(0.035, 0.07, 0.19);
    var topo = vec3<f32>(0.01, 0.025, 0.09);
    // Hora azul.
    var k = smoothstep(-0.30, -0.12, h);
    base = mix(base, vec3<f32>(0.38, 0.34, 0.58), k);
    meio = mix(meio, vec3<f32>(0.16, 0.24, 0.52), k);
    topo = mix(topo, vec3<f32>(0.05, 0.10, 0.30), k);
    // Sol no horizonte: rosado de manhã, laranja e roxo à tarde.
    k = smoothstep(-0.12, -0.01, h);
    base = mix(base, mix(vec3<f32>(1.0, 0.42, 0.20), vec3<f32>(1.0, 0.64, 0.52), m), k);
    meio = mix(meio, mix(vec3<f32>(0.90, 0.42, 0.56), vec3<f32>(0.82, 0.60, 0.74), m), k);
    topo = mix(topo, mix(vec3<f32>(0.24, 0.23, 0.54), vec3<f32>(0.28, 0.38, 0.66), m), k);
    // Hora dourada.
    k = smoothstep(0.01, 0.16, h);
    base = mix(base, mix(vec3<f32>(1.0, 0.72, 0.38), vec3<f32>(0.99, 0.83, 0.63), m), k);
    meio = mix(meio, mix(vec3<f32>(0.70, 0.58, 0.76), vec3<f32>(0.66, 0.73, 0.89), m), k);
    topo = mix(topo, mix(vec3<f32>(0.25, 0.39, 0.70), vec3<f32>(0.27, 0.47, 0.75), m), k);
    // Dia.
    k = smoothstep(0.16, 0.45, h);
    base = mix(base, vec3<f32>(0.68, 0.83, 0.96), k);
    meio = mix(meio, vec3<f32>(0.40, 0.64, 0.90), k);
    topo = mix(topo, vec3<f32>(0.20, 0.45, 0.76), k);
    // Meio-dia, azul mais fundo.
    k = smoothstep(0.45, 0.90, h);
    base = mix(base, vec3<f32>(0.62, 0.79, 0.95), k);
    meio = mix(meio, vec3<f32>(0.29, 0.53, 0.83), k);
    topo = mix(topo, vec3<f32>(0.14, 0.34, 0.66), k);

    // No lado oposto ao sol o horizonte fica rosado.
    let lado = dot(normalize(d.xz + vec2<f32>(0.0001, 0.0)), normalize(frame.sun_direction.xz + vec2<f32>(0.0001, 0.0))) * 0.5 + 0.5;
    base = mix(base, meio * vec3<f32>(0.95, 0.95, 1.05), crepusculo() * (1.0 - lado * lado));

    let alto = sqrt(clamp(d.y, 0.0, 1.0));
    var c = mix(base, meio, smoothstep(0.02, 0.45, alto));
    c = mix(c, topo, smoothstep(0.30, 0.95, alto));

    // Chuva deixa tudo cinza e mais escuro no alto.
    let cinza = dot(c, vec3<f32>(0.3, 0.55, 0.15));
    c = mix(c, vec3<f32>(cinza * 0.85, cinza * 0.9, cinza) * (0.85 - 0.3 * alto), frame.rain * 0.85);
    // Tons fechados (floresta escura) também escurecem o céu.
    let sombrio = 1.0 - clamp((clima_ceu.a - 0.7) * 2.0, 0.0, 0.25) * atmosfera * (1.0 - step(0.7, clima_ceu.r));
    return tingir(lin(c), clima_ceu.rgb, clima_ceu.a * (1.0 - 0.45 * alto)) * sombrio;
}

// Rajadas de vento: faixas que atravessam o mundo. 0 calmo, 1 no pico.
fn rajada(xz: vec2<f32>) -> f32 {
    let ao_longo = dot(xz, vec2<f32>(0.87, 0.50));
    let de_lado = dot(xz, vec2<f32>(-0.50, 0.87));
    // O vento vem em momentos: quase calmo, depois uma rajada de alguns segundos.
    let momento = smoothstep(0.15, 0.75, sin(frame.time * 0.23) + 0.5 * sin(frame.time * 0.097 + 1.3));
    return smoothstep(0.45, 1.0, sin(ao_longo * 0.13 - frame.time * 1.7 + 2.0 * sin(de_lado * 0.047))) * max(momento, frame.rain * 0.6);
}

// Névoa: a do jogo, mais uma faixa que só esconde o limite do mundo gerado, na cor do bioma.
// Nada perto de você é encoberto.
fn aplicar_neblina(cor: vec3<f32>, pos: vec3<f32>, luz_ceu: f32) -> vec3<f32> {
    let ceu_aberto = frame.dimension == 0 && frame.eye_in == 0u;
    var f = vanilla_fog(pos);
    if frame.eye_in == 0u {
        let longe = max(frame.render_distance, 64.0);
        let dist = max(length(pos.xz), abs(pos.y));
        let cedo = select(0.0, manha() * clima_extra.w, frame.dimension == 0);
        let comeco = longe * (0.82 - min(neblina * 0.25 + (clima_nevoa.a * 0.14 + cedo * 0.08) * nevoa_bioma, 0.34));
        let abrigo = select(1.0, smoothstep(0.1, 0.6, luz_ceu), frame.dimension == 0);
        f = max(f, smoothstep(comeco, longe * 0.98, dist) * abrigo);
    }
    // Perto da câmera não há névoa: pula a conta do céu.
    if f <= 0.002 {
        return cor;
    }
    var alvo = frame.fog_color;
    if ceu_aberto {
        let dir = pos / max(length(pos), 0.001);
        alvo = gradiente_ceu(vec3<f32>(dir.x, max(dir.y, 0.0), dir.z));
        alvo = tingir(alvo, clima_nevoa.rgb, clima_nevoa.a);
        alvo = mix(alvo, lin(vec3<f32>(0.95, 0.87, 0.82)), manha() * clima_extra.w * 0.5);
    } else if frame.eye_in == 0u {
        alvo = tingir(alvo, clima_nevoa.rgb, clima_nevoa.a * 1.3);
    }
    return mix(cor, alvo, f);
}

// Sol (ou lua) quente de um lado, sombra azul do outro. `tocha_cor` vem das luzes ao redor.
fn tom_da_luz(normal: vec3<f32>, luz: vec2<f32>, sol: f32, tocha_cor: vec3<f32>) -> vec3<f32> {
    let exposto = smoothstep(0.55, 0.95, luz.y);
    var tom = vec3<f32>(1.0);
    if frame.dimension == 0 {
        let de_frente = smoothstep(-0.05, 0.55, dot(normal, frame.light_direction)) * sol;
        let sol_baixo = mix(vec3<f32>(1.55, 0.88, 0.55), vec3<f32>(1.40, 0.98, 0.82), amanhecer());
        let sol_dia = mix(vec3<f32>(1.22, 1.08, 0.86), sol_baixo, crepusculo());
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

// Luz do item segurado, calculada pelo pack. A câmera fica na origem.
override luz_na_mao: f32 = 1.0;

fn cor_do_item(id: u32) -> vec3<f32> {
    switch id {
        case 101u: { return vec3<f32>(1.00, 0.55, 0.22); }
        case 102u: { return vec3<f32>(0.20, 0.65, 1.00); }
        case 103u: { return vec3<f32>(0.70, 0.10, 0.05); }
        case 104u: { return vec3<f32>(1.00, 0.75, 0.38); }
        case 105u: { return vec3<f32>(0.40, 0.85, 0.95); }
        case 106u: { return vec3<f32>(0.55, 0.22, 1.00); }
        case 107u: { return vec3<f32>(0.35, 1.00, 0.55); }
        case 108u: { return vec3<f32>(0.80, 0.70, 1.00); }
        default: { return vec3<f32>(0.0); }
    }
}

fn luz_segurada(pos: vec3<f32>, normal: vec3<f32>) -> vec3<f32> {
    let cor = max(cor_do_item(frame.held_item.x), cor_do_item(frame.held_item.y));
    let d = length(pos);
    let perto = clamp(1.0 - d / 13.0, 0.0, 1.0);
    let de_frente = 0.45 + 0.55 * max(dot(normal, -pos / max(d, 0.001)), 0.0);
    let chama = 1.0 + 0.05 * sin(frame.time * 9.0) * sin(frame.time * 5.3) * tremulacao;
    return cor * perto * perto * de_frente * chama * luz_na_mao;
}

override sombra_nuvens: f32 = 0.6;

// 0 ao sol, 1 debaixo de uma nuvem: segue as nuvens do céu.
fn nuvem_no_chao(pos: vec3<f32>) -> f32 {
    if perfil == 0u || sombra_nuvens <= 0.0 || nuvens <= 0.0 || frame.dimension != 0 || frame.light_direction.y < 0.12 {
        return 0.0;
    }
    let mundo = pos + frame.camera_position;
    if mundo.y >= NUVEM_BASE {
        return 0.0;
    }
    let t = (NUVEM_BASE + 4.0 - mundo.y) / frame.light_direction.y;
    let ponto = mundo.xz + frame.light_direction.xz * t + vento();
    return smoothstep(-0.03, 0.05, nuvem_massa_suave(ponto / NUVEM_CELULA));
}

// Reflexo do sol (ou da lua): lóbulo estreito conforme o polimento, mais forte de raspão.
fn brilho_do_sol(n: vec3<f32>, pos: vec3<f32>, liso: f32, base: f32) -> vec3<f32> {
    let v = -pos / max(length(pos), 0.001);
    let h = normalize(v + frame.light_direction);
    let p = 8.0 + liso * liso * 220.0;
    let d = pow(max(dot(n, h), 0.0), p) * (p + 8.0) * 0.04;
    let f = base + (1.0 - base) * pow(1.0 - max(dot(v, h), 0.0), 5.0);
    let sol_cor = mix(vec3<f32>(1.0, 0.93, 0.80), vec3<f32>(1.0, 0.55, 0.28), crepusculo());
    let luar = vec3<f32>(0.20, 0.28, 0.50);
    return lin(mix(luar, sol_cor, max(dia(), crepusculo()))) * min(d * f, 4.0) * (1.0 - frame.rain);
}

fn do_nether() -> bool {
    return frame.dimension == -1;
}

fn do_end() -> bool {
    return frame.dimension == 1;
}

// Cor do ar de cada bioma do Nether.
fn cor_do_nether() -> vec3<f32> {
    switch frame.biome_key {
        case 13u: { return vec3<f32>(1.00, 0.22, 0.16); }
        case 14u: { return vec3<f32>(0.10, 0.82, 0.72); }
        case 15u: { return vec3<f32>(0.25, 0.68, 0.95); }
        case 16u: { return vec3<f32>(0.72, 0.56, 0.56); }
        default: { return vec3<f32>(1.00, 0.42, 0.12); }
    }
}

// Luz própria de cada dimensão, para os blocos e mobs terem volume onde não há sol.
override atmosfera_nether: f32 = 1.0;
override atmosfera_end: f32 = 1.0;

fn luz_da_dimensao(n: vec3<f32>, pos: vec3<f32>) -> vec3<f32> {
    if do_nether() {
        // De baixo vem o calor da lava; de cima, a cor do bioma, mais fraca.
        let baixo = max(-n.y, 0.0);
        let cima = max(n.y, 0.0);
        let lados = 1.0 - abs(n.y);
        let funda = 1.0 - smoothstep(31.0, 90.0, pos.y + frame.camera_position.y);
        var tom = vec3<f32>(1.0);
        tom = mix(tom, vec3<f32>(1.55, 0.92, 0.62), (baixo + lados * 0.45) * (0.35 + 0.65 * funda));
        tom = mix(tom, cor_do_nether() * 0.6 + 0.62, cima * 0.55);
        return mix(vec3<f32>(1.0), tom, min(atmosfera_nether, 1.0));
    }
    if do_end() {
        // Luz violeta de um lado, turquesa fraca do outro: nada fica chapado.
        let chave = max(dot(n, vec3<f32>(0.40, 0.77, -0.50)), 0.0);
        let contra = max(dot(n, vec3<f32>(-0.60, 0.20, 0.77)), 0.0);
        var tom = vec3<f32>(0.80, 0.76, 0.98);
        tom += vec3<f32>(0.42, 0.28, 0.55) * chave + vec3<f32>(0.02, 0.26, 0.24) * contra;
        // O clarão do End ilumina de onde aparece.
        tom += vec3<f32>(0.90, 0.55, 1.10) * frame.end_flash * max(dot(n, frame.end_flash_direction) * 0.7 + 0.3, 0.0);
        return mix(vec3<f32>(1.0), tom, min(atmosfera_end, 1.0));
    }
    return vec3<f32>(1.0);
}

// Ruído barato para fumaça e névoa: só senos, sem textura.
fn fumaca(p: vec3<f32>, t: f32) -> f32 {
    let a = sin(p.x * 0.19 + t * 0.21 + sin(p.z * 0.13 - t * 0.11) * 2.0);
    let b = sin(p.z * 0.23 - t * 0.17 + sin(p.y * 0.31 - t * 0.4) * 1.6);
    let c = sin(p.y * 0.27 - t * 0.35 + p.x * 0.07);
    return clamp(0.5 + 0.34 * (a * b + c * 0.6), 0.0, 1.0);
}

// O ar do Nether e do End entre você e a superfície: distância na cor do bioma.
fn ar_da_dimensao(cor: vec3<f32>, pos: vec3<f32>) -> vec3<f32> {
    if frame.eye_in != 0u || !(do_nether() || do_end()) {
        return cor;
    }
    let dist = length(pos);
    let longe = smoothstep(6.0, 80.0, dist);
    let meio = pos * min(24.0 / max(dist, 0.001), 0.6) + frame.camera_position;
    if do_nether() {
        let forca = min(atmosfera_nether, 1.0);
        let tom = cor_do_nether();
        var rolo = 0.5;
        if perfil > 0u {
            rolo = fumaca(meio, frame.time);
        }
        var g = mix(cor, lin(tom * 0.34), longe * (0.20 + 0.34 * rolo) * forca);
        // Fumaça acesa pela lava lá embaixo.
        let baixo = 1.0 - smoothstep(31.0, 75.0, meio.y);
        g += lin(vec3<f32>(1.0, 0.36, 0.06)) * baixo * rolo * rolo * smoothstep(3.0, 40.0, dist) * 0.30 * forca;
        return g;
    }
    let forca = min(atmosfera_end, 1.0);
    var rolo = 0.5;
    if perfil > 0u {
        rolo = fumaca(meio * 0.7, frame.time * 0.5);
    }
    var g = mix(cor, lin(vec3<f32>(0.17, 0.09, 0.28)), longe * (0.18 + 0.28 * rolo) * forca);
    // Brilho que sobe do vazio.
    let vazio = 1.0 - smoothstep(20.0, 58.0, pos.y + frame.camera_position.y);
    g += lin(vec3<f32>(0.10, 0.42, 0.44)) * vazio * (0.15 + 0.35 * rolo) * smoothstep(4.0, 30.0, dist) * forca;
    g += lin(vec3<f32>(0.55, 0.30, 0.75)) * frame.end_flash * longe * 0.25 * forca;
    return g;
}
