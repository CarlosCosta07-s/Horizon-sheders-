// Blocos: luz quente e sombra fria, janelas acesas e água refletindo o céu.
override agua_bonita: bool = true;
override janelas: f32 = 1.0;

fn sol_visivel(pos: vec3<f32>, normal: vec3<f32>) -> f32 {
    if !sombras || frame.has_shadow == 0u {
        return 1.0;
    }
    let p = shadow_position(pos + normal * max(frame.shadow_center_texel * 2.0, 0.05));
    let luz = textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy, p.z - 0.0008);
    let borda = smoothstep(frame.shadow_distance * 0.75, frame.shadow_distance, length(pos.xz));
    return mix(luz, 1.0, borda);
}

fn material(input: MaterialInput) -> Surface {
    let luz_vanilla = input.shaded_tint.rgb * input.lightmap;
    var cor = input.albedo.rgb * luz_vanilla;
    var alfa = input.albedo.a * input.shaded_tint.a;

    cor *= tom_da_luz(input.normal, input.light, sol_visivel(input.position, input.normal));

    // Vidro iluminado por dentro à noite.
    if (input.tags & 1u) != 0u {
        let acesa = smoothstep(0.35, 0.8, input.light.x) * (1.0 - dia() * 0.9) * janelas;
        cor += lin(vec3<f32>(1.0, 0.70, 0.36)) * acesa * 0.9;
        if input.translucent {
            alfa = mix(alfa, max(alfa, 0.85), min(acesa, 1.0));
        }
    }

    if agua_bonita && input.fluid == 1u && input.normal.y > 0.9 && frame.eye_in == 0u && frame.dimension == 0 {
        let p = input.position.xz + frame.camera_position.xz;
        let t = frame.time;
        let onda = vec2<f32>(
            sin(p.x * 1.3 + p.y * 0.4 + t * 1.4) + sin(p.y * 2.7 - t * 1.9),
            sin(p.y * 1.1 - p.x * 0.6 + t * 1.1) + sin(p.x * 3.1 + t * 2.2),
        );
        let n = normalize(vec3<f32>(onda.x * 0.025, 1.0, onda.y * 0.025));
        let v = normalize(input.position);
        var r = reflect(v, n);
        r.y = abs(r.y);
        let fresnel = 0.12 + 0.8 * pow(1.0 - max(dot(-v, n), 0.0), 4.0);
        let ceu_aberto = smoothstep(0.55, 0.95, input.light.y);
        cor = mix(cor * 0.8, gradiente_ceu(r), fresnel * ceu_aberto);
        // Risquinhos de sol na água.
        let brilho = step(0.985, dot(r, frame.light_direction)) * ceu_aberto * (1.0 - frame.rain);
        cor += lin(vec3<f32>(1.0, 0.85, 0.62)) * brilho * mix(0.25, 1.0, dia());
        alfa = mix(0.7, 0.95, fresnel);
    }

    return Surface(vec4<f32>(aplicar_neblina(cor, input.position, input.light.y), alfa));
}
