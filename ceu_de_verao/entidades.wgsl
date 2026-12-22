// Mobs, jogadores, baús e itens: a mesma luz dos blocos.
override luz_colorida: f32 = 1.0;
fn entity(input: EntityInput) -> Surface {
    clima_ceu = bioma[0];
    clima_nevoa = bioma[1];
    clima_extra = bioma[2];
    let base = input.albedo.rgb * input.tint.rgb * input.shade;
    let gama = vec3<f32>(1.0 / 2.2);
    let piscando = pow(mix(pow(base, gama), pow(input.overlay.rgb, gama), input.overlay.a), vec3<f32>(2.2));
    var cor = piscando * input.lightmap;
    // Olhos brilhantes e a mão ficam com a cor do jogo.
    if !input.full_light && input.kind != 3u {
        var sol = 1.0;
        if sombras && frame.has_shadow != 0u && input.light.y >= 0.4 && length(input.position.xz) < frame.shadow_distance {
            let p = shadow_position(input.position + input.normal * max(frame.shadow_center_texel * 2.0, 0.08));
            sol = textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy, p.z - 0.0008);
        }
        var tocha = TOCHA_PADRAO;
        if input.light.x > 0.02 {
            let fonte = block_light_color(input.position);
            tocha = cor_tocha(vec4<f32>(fonte.rgb, fonte.a * luz_colorida), input.position);
        }
        cor *= tom_da_luz(input.normal, input.light, sol, tocha);
        cor *= luz_indireta(input.normal, input.light, sol);
        cor += piscando * (input.colored_light * luz_colorida * 0.8 + clarao(input.position) * input.light.y);
    }
    if input.kind != 3u {
        cor = aplicar_neblina(cor, input.position, input.light.y);
    }
    return Surface(vec4<f32>(cor, input.albedo.a * input.tint.a));
}
