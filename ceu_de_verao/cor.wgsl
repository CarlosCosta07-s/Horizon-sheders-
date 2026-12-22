// Cor final. Não lê pixels vizinhos, então o TAA com upscaling do jogo continua funcionando.
override saturacao: f32 = 1.15;
override vinheta: bool = true;
override adaptacao: f32 = 0.6;
override visao_humana: f32 = 1.0;

// Imita o olho: ofuscamento, visão noturna sem cor, foco no centro e reação ao corpo.
// Não lê pixels vizinhos.
fn olho_humano(cor: vec3<f32>, uv: vec2<f32>) -> vec3<f32> {
    var g = cor;
    let aspecto = frame.resolution.x / frame.resolution.y;
    let centro = (uv - 0.5) * vec2<f32>(aspecto, 1.0);
    let borda = smoothstep(0.35, 1.0, length(centro));
    var y = dot(g, vec3<f32>(0.2126, 0.7152, 0.0722));

    // No escuro as cores somem e puxam para o azul.
    let claridade = max(frame.eye_light_smooth.y * dia(), frame.eye_light_smooth.x);
    let escuro = (1.0 - claridade) * (1.0 - smoothstep(0.05, 0.45, y)) * (1.0 - frame.night_vision);
    g = mix(g, vec3<f32>(y) * vec3<f32>(0.82, 0.95, 1.25), escuro * 0.6 * visao_humana);

    // A visão periférica tem menos cor.
    y = dot(g, vec3<f32>(0.2126, 0.7152, 0.0722));
    g = mix(g, vec3<f32>(y), borda * 0.22 * visao_humana);

    // Sair da caverna ofusca até o olho se acostumar.
    let choque = clamp((frame.eye_light.y - frame.eye_light_smooth.y) * dia(), 0.0, 1.0);
    g = mix(g, vec3<f32>(1.0, 0.97, 0.92), choque * 0.45 * visao_humana);

    // Olhar para o sol clareia a vista ao redor dele.
    // As contas de matriz só quando o sol está no céu: isto roda em cada pixel da janela.
    var clip = vec4<f32>(0.0);
    if perfil > 0u && frame.sun_direction.y > 0.0 && frame.eye_in == 0u && frame.dimension == 0 && frame.eye_light_smooth.y > 0.05 {
        clip = frame.projection * vec4<f32>((frame.view * vec4<f32>(frame.sun_direction, 0.0)).xyz, 0.0);
    }
    if clip.w > 0.0 {
        let sol = clip.xy / clip.w * vec2<f32>(0.5, -0.5) + 0.5;
        let dist = length((uv - sol) * vec2<f32>(aspecto, 1.0));
        let veu = exp(-dist * 3.5) * frame.eye_light_smooth.y * (1.0 - frame.rain);
        g += vec3<f32>(1.0, 0.82, 0.55) * veu * 0.22 * visao_humana;
    }

    // Pouca vida: as cores esmaecem e a borda escurece. Sem pulsar, para não enjoar.
    if frame.health >= 0.0 && frame.health < 0.35 {
        let perigo = 1.0 - frame.health / 0.35;
        y = dot(g, vec3<f32>(0.2126, 0.7152, 0.0722));
        g = mix(g, vec3<f32>(y), perigo * 0.5 * visao_humana);
        g *= 1.0 - smoothstep(0.3, 0.9, length(centro)) * perigo * 0.45 * visao_humana;
    }
    if frame.is_hurt == 1u {
        g = mix(g, vec3<f32>(0.55, 0.04, 0.03), borda * 0.30 * visao_humana);
    }
    return g;
}

override particulas: bool = true;
override particulas_forca: f32 = 0.2;

fn tipo_do_bioma() -> u32 {
    switch frame.biome_key {
        case 36u: { return 14u; }
        case 1u: { return 3u; }
        case 2u: { return 3u; }
        case 21u: { return 3u; }
        case 22u: { return 10u; }
        case 4u: { return 1u; }
        case 23u: { return 1u; }
        case 5u: { return 1u; }
        case 24u: { return 2u; }
        case 6u: { return 2u; }
        case 25u: { return 9u; }
        case 8u: { return 9u; }
        case 26u: { return 9u; }
        case 9u: { return 4u; }
        case 11u: { return 5u; }
        case 12u: { return 4u; }
        case 30u: { return 12u; }
        case 31u: { return 10u; }
        case 13u: { return 7u; }
        case 14u: { return 5u; }
        case 15u: { return 8u; }
        case 16u: { return 6u; }
        case 17u: { return 7u; }
        case 18u: { return 9u; }
        case 19u: { return 8u; }
        case 20u: { return 1u; }
        case 34u: { return 11u; }
        case 35u: { return 13u; }
        default: { return 0u; }
    }
}

// Cor e quantidade; depois o movimento (de lado, para cima).
fn visual_da_particula(tipo: u32) -> array<vec4<f32>, 2> {
    switch tipo {
        case 1u: { return array<vec4<f32>, 2>(vec4<f32>(1.00, 0.95, 0.35, 0.055), vec4<f32>(0.00, 0.15, 0.0, 0.0)); }
        case 2u: { return array<vec4<f32>, 2>(vec4<f32>(1.00, 1.00, 1.00, 0.070), vec4<f32>(-0.05, 0.05, 0.0, 0.0)); }
        case 3u: { return array<vec4<f32>, 2>(vec4<f32>(0.95, 0.80, 0.52, 0.100), vec4<f32>(0.90, 0.02, 0.0, 0.0)); }
        case 4u: { return array<vec4<f32>, 2>(vec4<f32>(1.00, 0.68, 0.82, 0.050), vec4<f32>(0.16, -0.22, 0.0, 0.0)); }
        case 5u: { return array<vec4<f32>, 2>(vec4<f32>(0.65, 0.95, 1.00, 0.060), vec4<f32>(0.02, 0.06, 0.0, 0.0)); }
        case 6u: { return array<vec4<f32>, 2>(vec4<f32>(0.66, 0.64, 0.66, 0.110), vec4<f32>(0.05, -0.16, 0.0, 0.0)); }
        case 7u: { return array<vec4<f32>, 2>(vec4<f32>(1.00, 0.45, 0.10, 0.070), vec4<f32>(0.05, 0.30, 0.0, 0.0)); }
        case 8u: { return array<vec4<f32>, 2>(vec4<f32>(0.40, 0.85, 1.00, 0.035), vec4<f32>(0.02, 0.12, 0.0, 0.0)); }
        case 9u: { return array<vec4<f32>, 2>(vec4<f32>(0.80, 0.72, 0.95, 0.050), vec4<f32>(0.03, -0.04, 0.0, 0.0)); }
        case 10u: { return array<vec4<f32>, 2>(vec4<f32>(0.42, 0.78, 0.28, 0.035), vec4<f32>(0.14, -0.20, 0.0, 0.0)); }
        case 11u: { return array<vec4<f32>, 2>(vec4<f32>(0.62, 0.78, 0.95, 0.025), vec4<f32>(0.00, -1.10, 0.0, 0.0)); }
        case 12u: { return array<vec4<f32>, 2>(vec4<f32>(0.95, 0.80, 0.28, 0.035), vec4<f32>(0.12, -0.18, 0.0, 0.0)); }
        case 13u: { return array<vec4<f32>, 2>(vec4<f32>(0.88, 0.90, 0.20, 0.060), vec4<f32>(0.03, 0.14, 0.0, 0.0)); }
        case 14u: { return array<vec4<f32>, 2>(vec4<f32>(0.95, 0.50, 0.12, 0.060), vec4<f32>(0.16, -0.24, 0.0, 0.0)); }
        case 15u: { return array<vec4<f32>, 2>(vec4<f32>(0.62, 0.90, 0.95, 0.070), vec4<f32>(0.03, 0.07, 0.0, 0.0)); }
        case 16u: { return array<vec4<f32>, 2>(vec4<f32>(0.75, 0.72, 0.66, 0.025), vec4<f32>(0.02, -0.02, 0.0, 0.0)); }
        default: { return array<vec4<f32>, 2>(vec4<f32>(0.0), vec4<f32>(0.0)); }
    }
}

// Vagalumes, neve cintilante, areia, pétalas, esporos, cinzas, brasas e almas,
// em quadradinhos que flutuam à sua volta. Devolve cor e opacidade.
fn particulas_bioma(uv: vec2<f32>) -> vec4<f32> {
    var tipo = tipo_do_bioma();
    let caverna = frame.biome_key == 19u || frame.biome_key == 20u || frame.biome_key == 34u || frame.biome_key == 35u;
    var abrigo = 1.0;
    if frame.eye_in == 1u {
        tipo = 15u; // plâncton e bolhas
    } else if frame.eye_in != 0u {
        return vec4<f32>(0.0);
    } else if frame.dimension == 0 && !caverna {
        if frame.eye_light_smooth.y < 0.15 {
            tipo = 16u; // poeira em qualquer caverna
        } else {
            abrigo = smoothstep(0.65, 0.95, frame.eye_light_smooth.y);
        }
    }
    if tipo == 0u {
        return vec4<f32>(0.0);
    }
    // Vagalumes só quando escurece.
    if tipo == 1u && frame.biome_key != 20u {
        abrigo *= 1.0 - smoothstep(0.0, 0.25, frame.sun_direction.y);
    }
    if abrigo <= 0.0 {
        return vec4<f32>(0.0);
    }
    let v = frame.projection_inverse * vec4<f32>(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0, 0.5, 1.0);
    let d = (frame.view_inverse * vec4<f32>(normalize(v.xyz / v.w), 0.0)).xyz;
    let visual = visual_da_particula(tipo);
    var p = vec2<f32>(atan2(d.z, d.x), d.y) * 14.0 - visual[1].xy * frame.time * 3.0;
    let celula = floor(p);
    let h = fract(sin(dot(celula, vec2<f32>(127.1, 311.7))) * 43758.5453);
    if h > visual[0].a * 0.45 {
        return vec4<f32>(0.0);
    }
    let k = fract(h * 91.0);
    let centro = vec2<f32>(0.25 + 0.5 * k, 0.25 + 0.5 * fract(h * 57.0))
        + vec2<f32>(sin(frame.time * 1.3 + k * 6.28), cos(frame.time * 0.9 + k * 9.0)) * 0.18;
    let q = abs(p - celula - centro);
    var forma = 1.0 - step(0.022 + 0.022 * k, max(q.x, q.y));
    // Gotas são riscos em pé.
    if tipo == 11u {
        forma = 1.0 - step(0.015, q.x) - step(0.16, q.y);
    }
    if tipo == 3u {
        forma = 1.0 - step(0.02, q.y) - step(0.14, q.x);
    }
    var brilho = 1.0;
    if tipo == 1u || tipo == 2u || tipo == 8u {
        brilho = max(sin(frame.time * (1.5 + k * 2.0) + k * 30.0), 0.0);
    }
    let longe_dos_polos = 1.0 - smoothstep(0.6, 0.85, abs(d.y));
    var cor = visual[0].rgb;
    // Folhas de outono: vermelhas, laranjas e amarelas.
    if tipo == 14u {
        cor = mix(vec3<f32>(0.80, 0.16, 0.08), vec3<f32>(1.0, 0.78, 0.18), fract(h * 733.0));
    }
    return vec4<f32>(cor, clamp(forma, 0.0, 1.0) * brilho * abrigo * longe_dos_polos * 0.85 * atmosfera);
}

override mar: f32 = 1.0;
override cavernas: f32 = 1.0;

// Fachos de luz descendo pela água, e o pulso da cidade ancestral.
fn ambiente(cor: vec3<f32>, uv: vec2<f32>) -> vec3<f32> {
    var g = cor;
    if frame.eye_in == 1u && mar > 0.0 {
        let v = frame.projection_inverse * vec4<f32>(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0, 0.5, 1.0);
        let d = (frame.view_inverse * vec4<f32>(normalize(v.xyz / v.w), 0.0)).xyz;
        let a = atan2(d.z, d.x);
        let facho = max(sin(a * 17.0 + frame.time * 0.5) * sin(a * 7.0 - frame.time * 0.3), 0.0);
        g += vec3<f32>(0.25, 0.55, 0.60) * facho * smoothstep(-0.1, 0.8, d.y) * frame.eye_light_smooth.y * max(frame.sun_direction.y, 0.0) * 0.35 * mar;
    }
    if frame.biome_key == 19u && cavernas > 0.0 && frame.eye_light_smooth.y < 0.3 {
        // Uma borda escura e azulada, parada.
        let borda = smoothstep(0.35, 0.75, length(uv - 0.5));
        g = mix(g, vec3<f32>(0.0, 0.08, 0.11), borda * 0.25 * min(cavernas, 1.0));
    }
    if frame.eye_in == 1u && mar > 0.0 {
        let borda = smoothstep(0.25, 0.8, length(uv - 0.5));
        g = mix(g * vec3<f32>(0.90, 1.04, 1.08), vec3<f32>(0.02, 0.16, 0.24), borda * 0.35 * min(mar, 1.0));
    }
    return g;
}

override vibrancia: f32 = 0.5;

fn tonemap(input: TonemapInput) -> vec3<f32> {
    // Os olhos se adaptam: clareia devagar em cavernas e à noite.
    let claro = max(frame.eye_light_smooth.y * dia(), frame.eye_light_smooth.x);
    let exposicao = 1.0 + (1.0 - claro) * 0.3 * adaptacao;
    var g = pow(input.color * exposicao, vec3<f32>(1.0 / 2.2));
    // Segura o branco sem estourar.
    let sobra = max(g - 0.8, vec3<f32>(0.0));
    g = min(g, vec3<f32>(0.8)) + sobra / (1.0 + sobra * 5.0);
    let y = dot(g, vec3<f32>(0.2126, 0.7152, 0.0722));
    g = mix(vec3<f32>(y), g, saturacao);
    // Vibrância: aviva as cores apagadas sem estourar as que já são fortes.
    let croma = max(g.r, max(g.g, g.b)) - min(g.r, min(g.g, g.b));
    g = max(mix(vec3<f32>(y), g, 1.0 + vibrancia * 0.35 * (1.0 - clamp(croma * 1.6, 0.0, 1.0))), vec3<f32>(0.0));
    // Contraste de filme: meios-tons mais firmes, sem esmagar as sombras.
    g = mix(g, g * g * (3.0 - 2.0 * g), 0.14 * min(vibrancia * 2.0, 1.0));
    // Sombras um pouco azuis, luzes um pouco creme.
    g += mix(vec3<f32>(-0.008, 0.0, 0.025), vec3<f32>(0.015, 0.004, -0.012), smoothstep(0.15, 0.75, y));
    g = ambiente(g, input.uv);
    // O centro da tela, onde está a mira, fica limpo e não gasta conta.
    let livre = smoothstep(0.10, 0.40, length(input.uv - 0.5));
    if particulas && perfil > 0u && particulas_forca > 0.0 && livre > 0.0 {
        let pa = particulas_bioma(input.uv);
        g = mix(g, pa.rgb, clamp(pa.a * particulas_forca * livre, 0.0, 1.0));
    }
    g = olho_humano(g, input.uv);
    if vinheta {
        let d = input.uv - 0.5;
        g *= 1.0 - dot(d, d) * 0.28;
    }
    return lin(clamp(g, vec3<f32>(0.0), vec3<f32>(1.0)));
}
