// Mobs, jogadores, baús e itens: a mesma luz dos blocos, com contorno de luz e reflexos.
override luz_colorida: f32 = 1.0;
override luz_nos_mobs: f32 = 1.0;
override sombra_suave: bool = true;
override raios_volumetricos: f32 = 0.6;
override halos: f32 = 1.0;
override reflexos: f32 = 1.0;
override mar: f32 = 1.0;

fn ruido_de_tela(tela: vec2<f32>) -> f32 {
    return fract(52.9829189 * fract(dot(tela * frame.resolution, vec2<f32>(0.06711056, 0.00583715))));
}

fn amostra(p: vec3<f32>, d: vec2<f32>) -> f32 {
    return textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy + d, p.z - 0.0008);
}

fn sol_no_mob(input: EntityInput) -> f32 {
    if !sombras || frame.has_shadow == 0u || input.light.y < 0.4 || length(input.position.xz) >= frame.shadow_distance {
        return 1.0;
    }
    let p = shadow_position(input.position + input.normal * max(frame.shadow_center_texel * 2.0, 0.08));
    if !sombra_suave || perfil == 0u {
        return amostra(p, vec2<f32>(0.0));
    }
    let r = 1.2 / max(frame.shadow_resolution, 1.0);
    return (amostra(p, vec2<f32>(r, 0.4 * r)) + amostra(p, vec2<f32>(-r, -0.4 * r))) * 0.5;
}

fn entity(input: EntityInput) -> Surface {
    clima_ceu = bioma[0];
    clima_nevoa = bioma[1];
    clima_extra = bioma[2];
    let base = input.albedo.rgb * input.tint.rgb * input.shade;
    let gama = vec3<f32>(1.0 / 2.2);
    let piscando = pow(mix(pow(base, gama), pow(input.overlay.rgb, gama), input.overlay.a), vec3<f32>(2.2));
    var cor = piscando * input.lightmap;
    let mao = input.kind == 3u;
    let dist = length(input.position);
    // Olhos e partes que brilham saltam no escuro.
    if input.full_light {
        cor *= 1.0 + 0.35 * (1.0 - dia() * frame.eye_light_smooth.y);
    } else {
        var tocha = TOCHA_PADRAO;
        if input.light.x > 0.02 {
            let fonte = block_light_color(input.position);
            tocha = cor_tocha(vec4<f32>(fonte.rgb, fonte.a * luz_colorida), input.position);
        }
        var sol = 1.0;
        if !mao {
            sol = sol_no_mob(input);
            if input.light.y > 0.55 {
                sol *= 1.0 - nuvem_no_chao(input.position) * sombra_nuvens;
            }
        }
        cor *= tom_da_luz(input.normal, input.light, sol, tocha);
        cor *= luz_indireta(input.normal, input.light, sol);
        cor *= luz_da_dimensao(input.normal, input.position);
        cor += piscando * (input.colored_light * luz_colorida * 0.8 + clarao(input.position) * input.light.y);

        if luz_nos_mobs > 0.0 && !mao && perfil > 0u {
            let v = -input.position / max(dist, 0.001);
            let borda = pow(1.0 - clamp(dot(input.normal, v), 0.0, 1.0), 3.0);
            let exposto = smoothstep(0.6, 0.95, input.light.y);
            // Contorno de sol quando o mob está contra a luz.
            if frame.dimension == 0 {
                let contra = pow(max(dot(-v, frame.light_direction), 0.0), 3.0);
                let sol_cor = mix(vec3<f32>(1.0, 0.86, 0.60), vec3<f32>(1.0, 0.52, 0.34), crepusculo());
                let ceu = gradiente_ceu(vec3<f32>(0.0, 1.0, 0.0));
                cor += (piscando + 0.04) * (lin(sol_cor) * contra * sol * max(dia(), 0.12) * 1.6 + ceu * 0.35) * borda * exposto * luz_nos_mobs * (1.0 - frame.rain);
                if reflexos > 0.0 && sol > 0.01 && perfil == 2u {
                    cor += brilho_do_sol(input.normal, input.position, 0.30, 0.03) * sol * exposto * reflexos * 0.5;
                }
                // Molhado de chuva: reflete o céu.
                if frame.rain > 0.0 && frame.precipitation == 1u && exposto > 0.0 {
                    cor = mix(cor * (1.0 - 0.15 * exposto * frame.rain), ceu, borda * frame.rain * exposto * 0.35);
                }
            }
            // Contorno na cor da tocha, da lava, do portal.
            cor += (piscando + 0.02) * lin(tocha * 0.55) * input.light.x * input.light.x * borda * luz_nos_mobs * (1.0 - exposto * dia());
            if do_nether() {
                cor += (piscando + 0.02) * lin(cor_do_nether()) * borda * 0.35 * luz_nos_mobs;
            } else if do_end() {
                cor += (piscando + 0.02) * vec3<f32>(0.20, 0.07, 0.42) * borda * luz_nos_mobs;
            }
        }
        // Debaixo d'água a rede de luz passa também pelos peixes e afogados.
        if frame.eye_in == 1u && !mao && mar > 0.0 {
            let p = input.position.xz + frame.camera_position.xz + vec2<f32>(input.position.y * 0.4);
            let a = sin(p.x * 2.1 + frame.time * 1.3 + sin(p.y * 1.7 - frame.time));
            let c2 = sin(p.y * 2.3 - frame.time * 1.1 + sin(p.x * 1.9 + frame.time * 0.8));
            let rede = pow(1.0 - abs(a + c2) * 0.5, 4.0);
            cor += piscando * vec3<f32>(0.55, 0.95, 1.0) * rede * smoothstep(0.2, 0.9, input.light.y) * max(dia(), 0.15) * 0.8 * mar;
        }
    }
    cor += piscando * luz_segurada(input.position, input.normal) * select(1.0, 0.35, mao);
    if !mao {
        if frame.eye_in == 1u && mar > 0.0 {
            let passa = exp(-dist * vec3<f32>(0.060, 0.022, 0.014) * min(mar, 1.0));
            cor = cor * passa + lin(vec3<f32>(0.03, 0.30, 0.42)) * (1.0 - passa.g) * max(dia(), 0.15);
        }
        cor = aplicar_neblina(cor, input.position, input.light.y);
        cor = ar_da_dimensao(cor, input.position);
        // Os fachos e halos passam na frente dos mobs também.
        if perfil > 0u && raios_volumetricos > 0.0 && sombras && frame.has_shadow != 0u && frame.dimension == 0 && frame.eye_in == 0u && dia() > 0.5 {
            let rumo = max(dot(input.position / max(dist, 0.001), frame.light_direction), 0.0);
            let peso = (0.02 + 0.20 * rumo * rumo * rumo * rumo) * (0.35 + 0.65 * max(crepusculo(), manha())) * (1.0 - frame.rain) * frame.eye_light_smooth.y * raios_volumetricos;
            if peso > select(0.018, 0.008, perfil == 2u) {
                let comp = min(dist, frame.shadow_distance * 0.8);
                let jit = ruido_de_tela(input.screen);
                var soma = 0.0;
                for (var i = 0; i < 4; i++) {
                    let q = shadow_position(input.position / max(dist, 0.001) * comp * (f32(i) + jit) / 4.0);
                    soma += amostra(q, vec2<f32>(0.0));
                }
                let tom = mix(vec3<f32>(1.0, 0.88, 0.66), vec3<f32>(1.0, 0.60, 0.38), crepusculo());
                cor += lin(tom) * soma * 0.25 * clamp(comp / 24.0, 0.0, 1.0) * peso;
            }
        }
    }
    return Surface(vec4<f32>(cor, input.albedo.a * input.tint.a));
}
