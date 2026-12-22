// Chuva: fios finos com a cor do céu, gotas que cintilam e brilho perto das luzes.
override chuva_bonita: f32 = 1.0;

fn weather(input: WeatherInput) -> vec4<f32> {
    let mundo = input.position + frame.camera_position;
    var cor = input.color.rgb;
    var alfa = input.color.a;
    let ceu = gradiente_ceu(vec3<f32>(0.0, 0.3, 1.0));
    let tocha = TOCHA_PADRAO * input.light.x * input.light.x;
    if input.snow {
        cor *= mix(vec3<f32>(0.35, 0.45, 0.70), vec3<f32>(1.0), dia()) + tocha;
    } else {
        // Trechos mais claros descem pelo fio, como gotas.
        let coluna = floor(mundo.x * 3.0) * 0.37 + floor(mundo.z * 3.0) * 0.71;
        let gota = smoothstep(0.75, 1.0, fract(mundo.y * 0.45 + frame.time * 3.5 + coluna));
        let nova = ceu * 1.3 + 0.06 + tocha * 0.9 + vec3<f32>(gota * 0.3);
        cor = mix(cor * (0.2 + 0.8 * dia()), nova, min(chuva_bonita, 1.0));
        alfa *= mix(1.0, 0.45 + 0.75 * gota, min(chuva_bonita, 1.0));
    }
    cor += clarao(input.position);
    return vec4<f32>(aplicar_neblina(cor, input.position, input.light.y), alfa);
}
