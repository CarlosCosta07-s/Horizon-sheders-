// Cor final. Não lê pixels vizinhos, então o TAA com upscaling do jogo continua funcionando.
override saturacao: f32 = 1.15;
override vinheta: bool = true;

fn tonemap(input: TonemapInput) -> vec3<f32> {
    var g = pow(input.color, vec3<f32>(1.0 / 2.2));
    // Segura o branco sem estourar.
    let sobra = max(g - 0.8, vec3<f32>(0.0));
    g = min(g, vec3<f32>(0.8)) + sobra / (1.0 + sobra * 5.0);
    let y = dot(g, vec3<f32>(0.2126, 0.7152, 0.0722));
    g = mix(vec3<f32>(y), g, saturacao);
    // Sombras um pouco azuis, luzes um pouco creme.
    g += mix(vec3<f32>(-0.008, 0.0, 0.025), vec3<f32>(0.015, 0.004, -0.012), smoothstep(0.15, 0.75, y));
    if vinheta {
        let d = input.uv - 0.5;
        g *= 1.0 - dot(d, d) * 0.28;
    }
    return lin(clamp(g, vec3<f32>(0.0), vec3<f32>(1.0)));
}
