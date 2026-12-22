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
    let no_olho = frame.view * vec4<f32>(frame.sun_direction, 0.0);
    let clip = frame.projection * vec4<f32>(no_olho.xyz, 0.0);
    if clip.w > 0.0 && frame.sun_direction.y > 0.0 && frame.eye_in == 0u && frame.dimension == 0 {
        let sol = clip.xy / clip.w * vec2<f32>(0.5, -0.5) + 0.5;
        let dist = length((uv - sol) * vec2<f32>(aspecto, 1.0));
        let veu = exp(-dist * 3.5) * frame.eye_light_smooth.y * (1.0 - frame.rain);
        g += vec3<f32>(1.0, 0.82, 0.55) * veu * 0.22 * visao_humana;
    }

    // Pouca vida fecha a visão, com um pulso como o coração. No criativo health é -1.
    if frame.health >= 0.0 && frame.health < 0.35 {
        let perigo = (1.0 - frame.health / 0.35) * (0.85 + 0.15 * sin(frame.time * 6.0));
        y = dot(g, vec3<f32>(0.2126, 0.7152, 0.0722));
        g = mix(g, vec3<f32>(y), perigo * 0.6 * visao_humana);
        g *= 1.0 - smoothstep(0.2, 0.9, length(centro)) * perigo * 0.65 * visao_humana;
    }
    if frame.is_hurt == 1u {
        g = mix(g, vec3<f32>(0.55, 0.04, 0.03), borda * 0.55 * visao_humana);
    }
    // Correndo, a atenção vai para o centro.
    if frame.is_sprinting == 1u {
        g *= 1.0 - borda * 0.12 * visao_humana;
    }
    return g;
}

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
    // Sombras um pouco azuis, luzes um pouco creme.
    g += mix(vec3<f32>(-0.008, 0.0, 0.025), vec3<f32>(0.015, 0.004, -0.012), smoothstep(0.15, 0.75, y));
    g = olho_humano(g, input.uv);
    if vinheta {
        let d = input.uv - 0.5;
        g *= 1.0 - dot(d, d) * 0.28;
    }
    return lin(clamp(g, vec3<f32>(0.0), vec3<f32>(1.0)));
}
