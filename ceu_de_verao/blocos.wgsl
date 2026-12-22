// Blocos: luz quente e sombra fria, janelas acesas e água refletindo o céu.
override agua_bonita: bool = true;
override janelas: f32 = 1.0;
override luz_colorida: f32 = 1.0;
override sombra_nuvens: f32 = 0.6;
override sombra_suave: bool = true;
override cor_vidro: f32 = 1.0;
override brilho_blocos: f32 = 1.0;
override chao_molhado: bool = true;

// 0 ao sol, 1 debaixo de uma nuvem: segue as nuvens do céu.
fn nuvem_no_chao(pos: vec3<f32>) -> f32 {
    if sombra_nuvens <= 0.0 || nuvens <= 0.0 || frame.dimension != 0 || frame.light_direction.y < 0.12 {
        return 0.0;
    }
    let mundo = pos + frame.camera_position;
    if mundo.y >= NUVEM_BASE {
        return 0.0;
    }
    let t = (NUVEM_BASE + 4.0 - mundo.y) / frame.light_direction.y;
    let ponto = mundo.xz + frame.light_direction.xz * t + vento();
    return smoothstep(-0.03, 0.05, nuvem_massa(ponto / NUVEM_CELULA - 0.5));
}

// Sombra do sol com borda suave.
fn sol_visivel(pos: vec3<f32>, normal: vec3<f32>) -> f32 {
    if !sombras || frame.has_shadow == 0u {
        return 1.0;
    }
    let p = shadow_position(pos + normal * max(frame.shadow_center_texel * 2.0, 0.05));
    let r = 1.2 / max(frame.shadow_resolution, 1.0);
    var luz = textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy, p.z - 0.0008);
    if sombra_suave {
        luz = (textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy + vec2<f32>(r, 0.4 * r), p.z - 0.0008)
            + textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy - vec2<f32>(r, 0.4 * r), p.z - 0.0008)
            + textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy + vec2<f32>(-0.4 * r, r), p.z - 0.0008)
            + textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy - vec2<f32>(-0.4 * r, r), p.z - 0.0008)) * 0.25;
    }
    let borda = smoothstep(frame.shadow_distance * 0.75, frame.shadow_distance, length(pos.xz));
    return mix(luz, 1.0, borda);
}

// A cor que o sol ganha ao atravessar vidro colorido ou água.
fn filtro_do_sol(pos: vec3<f32>, normal: vec3<f32>) -> vec3<f32> {
    if !sombras || frame.has_shadow == 0u || cor_vidro <= 0.0 {
        return vec3<f32>(1.0);
    }
    let p = shadow_position(pos + normal * max(frame.shadow_center_texel * 2.0, 0.05));
    let livre = textureSampleCompareLevel(shadow_map_translucent, shadow_sampler, p.xy, p.z - 0.0008);
    if livre >= 1.0 {
        return vec3<f32>(1.0);
    }
    let tam = vec2<f32>(textureDimensions(shadow_color));
    let cor = textureLoad(shadow_color, vec2<i32>(clamp(p.xy * tam, vec2<f32>(0.0), tam - 1.0)), 0).rgb;
    return mix(vec3<f32>(1.0), cor * 1.7 + 0.08, (1.0 - livre) * cor_vidro);
}

fn material(input: MaterialInput) -> Surface {
    let luz_vanilla = input.shaded_tint.rgb * input.lightmap;
    var cor = input.albedo.rgb * luz_vanilla;
    var alfa = input.albedo.a * input.shaded_tint.a;

    let fonte = block_light_color(input.position);
    let tocha = cor_tocha(vec4<f32>(fonte.rgb, fonte.a * luz_colorida), input.position);
    let coberto = nuvem_no_chao(input.position) * sombra_nuvens * smoothstep(0.55, 0.95, input.light.y) * dia();
    let sol = sol_visivel(input.position, input.normal) * (1.0 - coberto);
    cor *= tom_da_luz(input.normal, input.light, sol, tocha) * (1.0 - coberto * 0.25);

    cor *= luz_indireta(input.normal, input.light, sol);
    if !input.translucent {
        let filtro = filtro_do_sol(input.position, input.normal);
        cor *= mix(vec3<f32>(1.0), filtro, sol * dia() * smoothstep(0.3, 0.8, input.light.y));
    }

    // Chuva: superfícies escurecem e o chão reflete o céu.
    if chao_molhado && frame.wetness > 0.0 && frame.precipitation == 1u && frame.dimension == 0 && input.fluid == 0u {
        let molhado = frame.wetness * smoothstep(0.85, 0.95, input.light.y);
        cor *= 1.0 - molhado * 0.22;
        if input.normal.y > 0.9 {
            let v = normalize(input.position);
            let fresnel = 0.05 + 0.6 * pow(1.0 - max(-v.y, 0.0), 4.0);
            cor = mix(cor, gradiente_ceu(vec3<f32>(v.x, abs(v.y), v.z)), fresnel * molhado);
        }
    }

    // Blocos luminosos brilham com a própria cor, nas partes claras da textura.
    if input.emission > 0.0 {
        let claro = max(input.albedo.r, max(input.albedo.g, input.albedo.b));
        let aceso = input.emission * smoothstep(0.18, 0.65, claro) * min(brilho_blocos, 1.0);
        cor = mix(cor, input.albedo.rgb * (1.0 + 0.6 * brilho_blocos), aceso);
    }

    // Itens brilhantes na mão ou no chão, partículas e raios.
    cor += input.albedo.rgb * (input.colored_light * luz_colorida * 0.8 + clarao(input.position) * input.light.y);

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
