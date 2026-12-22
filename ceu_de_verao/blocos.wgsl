// Blocos: luz quente e sombra fria, janelas acesas e água refletindo o céu.
override agua_bonita: bool = true;
override reflexos: f32 = 1.0;
override lava_viva: f32 = 1.0;
override janelas: f32 = 1.0;
override luz_colorida: f32 = 1.0;
override sombra_suave: bool = true;
override cor_vidro: f32 = 1.0;
override brilho_blocos: f32 = 1.0;
override chao_molhado: bool = true;
override espuma: bool = true;
override rajadas: f32 = 1.0;
override forca_sombra: f32 = 0.5;
override raios_volumetricos: f32 = 0.6;
override folhagem_volume: f32 = 1.0;
override folhas_outono: f32 = 0.35;

// Inclinação da superfície: soma de ondas em várias direções, com cristas mais agudas.
fn ondas_agua(p: vec2<f32>, t: f32, perto: f32) -> vec2<f32> {
    var soma = vec2<f32>(0.0);
    var dir = vec2<f32>(0.87, 0.50);
    var freq = 0.55;
    var forca = 0.040;
    for (var i = 0; i < select(5, 3, perfil == 0u); i++) {
        let fase = dot(p, dir) * freq + t * (0.9 + freq * 0.6) + soma.x * 9.0;
        let some = select(1.0, perto, i > 2);
        soma += dir * cos(fase) * exp(sin(fase) - 1.0) * forca * some;
        dir = vec2<f32>(dir.x * -0.42 - dir.y * 0.91, dir.x * 0.91 + dir.y * -0.42);
        freq *= 1.75;
        forca *= 0.78;
    }
    return soma;
}

// Ruído fixo por pixel: esconde os degraus de poucas amostras sem chiar.
fn ruido_de_tela(tela: vec2<f32>) -> f32 {
    return fract(52.9829189 * fract(dot(tela * frame.resolution, vec2<f32>(0.06711056, 0.00583715))));
}

override qualidade_volume: u32 = 0u;
override halos: f32 = 1.0;

// Luz no ar: caminha da câmera até a superfície e soma onde o sol (ou a lua) passa.
// Perto do chão o ar é mais denso, então os fachos aparecem mais embaixo.
fn facho_volumetrico(pos: vec3<f32>, tela: vec2<f32>) -> f32 {
    let dist = length(pos);
    let comp = min(dist, frame.shadow_distance * 0.8);
    let dir = pos / max(dist, 0.001);
    let ruido_px = ruido_de_tela(tela);
    var n = 6;
    if qualidade_volume == 0u {
        n = 4;
    }
    if qualidade_volume == 2u {
        n = 10;
    }
    var soma = 0.0;
    for (var i = 0; i < n; i++) {
        let ponto = dir * comp * (f32(i) + ruido_px) / f32(n);
        let q = shadow_position(ponto);
        let denso = 1.0 - 0.6 * smoothstep(64.0, 120.0, ponto.y + frame.camera_position.y);
        soma += textureSampleCompareLevel(shadow_map, shadow_sampler, q.xy, q.z - 0.0008) * denso;
    }
    return soma / f32(n) * clamp(comp / 24.0, 0.0, 1.0);
}

// Halo colorido no ar em volta de tochas, lanternas, lava e portais.
fn halo_no_ar(pos: vec3<f32>, tela: vec2<f32>) -> vec3<f32> {
    let dist = length(pos);
    let comp = min(dist, 18.0);
    let dir = pos / max(dist, 0.001);
    let ruido_px = ruido_de_tela(tela);
    var soma = vec3<f32>(0.0);
    let n = select(2, 4, perfil == 2u);
    for (var i = 0; i < n; i++) {
        let f = block_light_color(dir * comp * (f32(i) + ruido_px) / f32(n));
        soma += f.rgb * f.a * f.a * f.a;
    }
    return soma / f32(n) * clamp(comp / 10.0, 0.0, 1.0);
}

// Uma leitura do mapa de sombras.
fn amostra(p: vec3<f32>, desvio: vec2<f32>) -> f32 {
    return textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy + desvio, p.z - 0.0008);
}

// Sombra do sol com borda suave.
fn sol_visivel(pos: vec3<f32>, normal: vec3<f32>, luz_ceu: f32) -> f32 {
    if !sombras || frame.has_shadow == 0u || luz_ceu < 0.4 {
        return 1.0;
    }
    // De costas para o sol já é sombra.
    if dot(normal, frame.light_direction) <= -0.05 {
        return 0.0;
    }
    let distancia = length(pos.xz);
    if distancia >= frame.shadow_distance {
        return 1.0;
    }
    let p = shadow_position(pos + normal * max(frame.shadow_center_texel * 2.0, 0.05));
    var luz = 0.0;
    if sombra_suave && perfil > 0u {
        let r = 1.2 / max(frame.shadow_resolution, 1.0);
        let dois = amostra(p, vec2<f32>(r, 0.4 * r)) + amostra(p, vec2<f32>(-r, -0.4 * r));
        // As outras duas leituras só na borda da sombra.
        if dois <= 0.0 || dois >= 2.0 {
            luz = dois * 0.5;
        } else {
            luz = (dois + amostra(p, vec2<f32>(-0.4 * r, r)) + amostra(p, vec2<f32>(0.4 * r, -r))) * 0.25;
        }
    } else {
        luz = amostra(p, vec2<f32>(0.0));
    }
    return mix(luz, 1.0, smoothstep(frame.shadow_distance * 0.75, frame.shadow_distance, distancia));
}

// A cor que o sol ganha ao atravessar vidro colorido ou água.
fn filtro_do_sol(pos: vec3<f32>, normal: vec3<f32>) -> vec3<f32> {
    if perfil < 2u || !sombras || frame.has_shadow == 0u || cor_vidro <= 0.0 {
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

// Quanta água há entre a superfície e o que está atrás dela, em blocos na vertical.
fn fundura(input: MaterialInput) -> f32 {
    let d = textureLoad(opaque_depth, vec2<i32>(input.screen * frame.resolution), 0);
    if d <= 0.0 {
        return 16.0;
    }
    let h = frame.projection_inverse * vec4<f32>(input.screen.x * 2.0 - 1.0, 1.0 - input.screen.y * 2.0, d, 1.0);
    let atras = length(h.xyz / h.w);
    let aqui = length(input.position);
    return max(atras - aqui, 0.0) * abs(input.position.y) / max(aqui, 0.001);
}

// Anéis dos pingos de chuva, um por quadradinho.
fn pingos(p: vec2<f32>) -> f32 {
    let celula = floor(p * 1.5);
    let h = fract(sin(dot(celula, vec2<f32>(12.9898, 78.233))) * 43758.5453);
    let fase = fract(frame.time * 1.4 + h * 7.0);
    let centro = vec2<f32>(0.3 + 0.4 * h, 0.3 + 0.4 * fract(h * 13.0));
    let anel = abs(length(fract(p * 1.5) - centro) - fase * 0.3);
    return (1.0 - smoothstep(0.01, 0.05, anel)) * (1.0 - fase);
}

override cavernas: f32 = 1.0;
override mar: f32 = 1.0;

// Rede de luz que o sol desenha no fundo da água.
fn causticas(p: vec2<f32>) -> f32 {
    let t = frame.time;
    let a = sin(p.x * 2.1 + t * 1.3 + sin(p.y * 1.7 - t));
    let b = sin(p.y * 2.3 - t * 1.1 + sin(p.x * 1.9 + t * 0.8));
    let linha = 1.0 - abs(a + b) * 0.5;
    return linha * linha * linha * linha;
}

fn material(input: MaterialInput) -> Surface {
    clima_ceu = bioma[0];
    clima_nevoa = bioma[1];
    clima_extra = bioma[2];
    let luz_vanilla = input.shaded_tint.rgb * input.lightmap;
    var cor = input.albedo.rgb * luz_vanilla;
    var alfa = input.albedo.a * input.shaded_tint.a;
    // Na água a textura em blocos quase some: sobra a cor do bioma, lisa.
    var base = input.albedo.rgb;
    if agua_bonita && input.fluid == 1u {
        base = mix(base, vec3<f32>(0.42), 0.92);
        cor = base * luz_vanilla;
    }

    var funda = 16.0;
    if input.translucent && input.fluid == 1u && agua_bonita {
        funda = fundura(input);
    }

    var tocha = TOCHA_PADRAO;
    if input.light.x > 0.02 {
        let fonte = block_light_color(input.position);
        tocha = cor_tocha(vec4<f32>(fonte.rgb, fonte.a * luz_colorida), input.position);
    }
    let claro_dia = dia();
    var coberto = 0.0;
    if input.light.y > 0.55 && claro_dia > 0.0 {
        coberto = nuvem_no_chao(input.position) * sombra_nuvens * smoothstep(0.55, 0.95, input.light.y) * claro_dia;
    }
    let sol = sol_visivel(input.position, input.normal, input.light.y) * (1.0 - coberto);
    cor *= tom_da_luz(input.normal, input.light, sol, tocha) * (1.0 - coberto * 0.25);
    cor *= luz_indireta(input.normal, input.light, sol);
    // Sombra mais marcada de dia, só a céu aberto.
    if frame.dimension == 0 {
        cor *= 1.0 - (1.0 - sol) * forca_sombra * 0.3 * claro_dia * smoothstep(0.7, 0.95, input.light.y) * (1.0 - frame.rain);
    }
    cor += input.albedo.rgb * luz_segurada(input.position, input.normal);
    cor *= luz_da_dimensao(input.normal, input.position);
    if do_end() {
        let borda = 1.0 - max(dot(input.normal, -normalize(input.position)), 0.0);
        cor += input.albedo.rgb * vec3<f32>(0.14, 0.05, 0.28) * borda * borda * min(atmosfera_end, 1.0);
    }
    // Lava viva: veias claras que correm devagar.
    if input.fluid == 2u && lava_viva > 0.0 && perfil > 0u {
        let m = input.position + frame.camera_position;
        let veia = fumaca(m * 6.0 + vec3<f32>(m.z, 0.0, m.x), frame.time * 2.0);
        cor *= 1.0 + (veia - 0.45) * 0.9 * lava_viva;
        cor += lin(vec3<f32>(1.0, 0.75, 0.25)) * smoothstep(0.72, 0.95, veia) * 0.45 * lava_viva;
    }

    // Reflexos como no visual vibrante: metais e pedras polidas refletem o céu e o sol.
    if reflexos > 0.0 && input.fluid == 0u && perfil > 0u && (perfil == 2u || input.material >= 16u) {
        var liso = 0.18;
        var base_f = 0.02;
        if input.material == 16u {
            liso = 0.80;
            base_f = 0.55;
        } else if input.material == 17u {
            liso = 0.90;
            base_f = 0.08;
        }
        let exposto = smoothstep(0.6, 0.95, input.light.y);
        if frame.dimension == 0 && sol > 0.01 && exposto > 0.0 {
            var especular = brilho_do_sol(input.normal, input.position, liso, base_f);
            if input.material == 16u {
                especular *= input.albedo.rgb * 1.6;
            }
            cor += especular * sol * exposto * reflexos * select(0.35, 1.0, input.material >= 16u);
        }
        if input.material == 16u || input.material == 17u {
            let v = normalize(input.position);
            let r = reflect(v, input.normal);
            let f = base_f + (1.0 - base_f) * pow(1.0 - max(dot(-v, input.normal), 0.0), 5.0);
            var ambiente_r = cor * 1.25;
            if frame.dimension == 0 {
                ambiente_r = mix(ambiente_r, gradiente_ceu(vec3<f32>(r.x, abs(r.y), r.z)), exposto);
            }
            ambiente_r += lin(tocha * 0.5) * input.light.x * input.light.x * 0.6;
            if input.material == 16u {
                ambiente_r *= input.albedo.rgb * 1.5 + 0.2;
            }
            cor = mix(cor, ambiente_r, min(f * 0.65 * reflexos, 0.7));
        }
    }

    if !input.translucent && sol > 0.001 && claro_dia > 0.01 && input.light.y > 0.3 {
        let filtro = filtro_do_sol(input.position, input.normal);
        cor *= mix(vec3<f32>(1.0), filtro, sol * claro_dia * smoothstep(0.3, 0.8, input.light.y));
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

    // A rajada passa pelo capim e pelas folhas como uma onda de luz.
    if rajadas > 0.0 && input.material >= 10u && input.material <= 13u && input.light.y > 0.8 {
        let onda = rajada(input.position.xz + frame.camera_position.xz);
        cor *= 1.0 + onda * 0.22 * rajadas * dia();
    }

    // Pingos no chão molhado.
    if chao_molhado && frame.rain > 0.0 && frame.precipitation == 1u && input.fluid == 0u && input.normal.y > 0.9 && input.light.y > 0.9 && frame.dimension == 0 {
        let p = input.position.xz + frame.camera_position.xz;
        if dot(input.position, input.position) < 576.0 {
            cor += gradiente_ceu(vec3<f32>(0.0, 1.0, 0.0)) * pingos(fract(p / 64.0) * 64.0) * frame.rain * 0.5;
        }
    }

    // Folhas com volume: a própria textura cria fundo e relevo, e o sol atravessa.
    if folhagem_volume > 0.0 && input.material == 10u {
        let claro = dot(input.albedo.rgb, vec3<f32>(0.2126, 0.7152, 0.0722));
        let relevo = mix(0.68, 1.28, smoothstep(0.03, 0.40, claro));
        cor *= mix(1.0, relevo, min(folhagem_volume, 1.0));
        // Copas com manchas douradas e alaranjadas, que mudam de lugar para lugar.
        let m = input.position + frame.camera_position - input.normal * 0.5;
        let mancha = smoothstep(0.1, 0.9, sin(m.x * 0.23 + sin(m.z * 0.17)) * sin(m.z * 0.19 + m.y * 0.31));
        cor *= mix(vec3<f32>(1.0), vec3<f32>(1.75, 0.95, 0.45), mancha * folhas_outono);
        let contra = pow(max(dot(normalize(input.position), frame.light_direction), 0.0), 6.0);
        cor += input.albedo.rgb * input.shaded_tint.rgb * vec3<f32>(1.0, 0.85, 0.45) * contra * sol * claro_dia * input.light.y * 0.9 * folhagem_volume;
    }

    // Blocos luminosos brilham com a própria cor, nas partes claras da textura.
    if input.emission > 0.0 {
        let claro = max(input.albedo.r, max(input.albedo.g, input.albedo.b));
        let aceso = input.emission * smoothstep(0.18, 0.65, claro) * min(brilho_blocos, 1.0);
        cor = mix(cor, input.albedo.rgb * (1.0 + 0.6 * brilho_blocos), aceso);
    }

    // Cavernas: sombra fria, na cor do bioma subterrâneo.
    let fundo_da_terra = (1.0 - smoothstep(0.0, 0.3, input.light.y)) * (1.0 - smoothstep(0.1, 0.8, input.light.x));
    if frame.dimension == 0 && cavernas > 0.0 && fundo_da_terra > 0.0 && frame.eye_in != 1u {
        var tom = vec3<f32>(0.86, 0.93, 1.14);
        if frame.biome_key == 19u {
            tom = vec3<f32>(0.62, 1.02, 1.20);
        }
        cor *= mix(vec3<f32>(1.0), tom, fundo_da_terra * min(cavernas, 1.0));
    }

    // Sculk da cidade ancestral: os pontos azuis pulsam em ondas lentas.
    if input.material == 15u && cavernas > 0.0 {
        let azul = smoothstep(0.02, 0.2, input.albedo.b - input.albedo.r);
        let mundo = input.position + frame.camera_position;
        let pulso = pow(0.5 + 0.5 * sin(frame.time * 1.6 - (mundo.x + mundo.z) * 0.25), 3.0);
        cor += input.albedo.rgb * azul * (0.35 + 1.6 * pulso) * cavernas;
    }

    // Debaixo d'água: rede de luz no fundo e nas pedras.
    if frame.eye_in == 1u && input.fluid == 0u && mar > 0.0 && input.normal.y > -0.5 {
        let p = input.position.xz + frame.camera_position.xz + vec2<f32>(input.position.y * 0.4);
        cor += input.albedo.rgb * vec3<f32>(0.55, 0.95, 1.0) * causticas(p) * smoothstep(0.2, 0.9, input.light.y) * max(dia(), 0.15) * 0.9 * mar;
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
        let perto = 1.0 - smoothstep(16.0, 56.0, length(input.position));
        let incl = ondas_agua(p, t, perto);
        let n = normalize(vec3<f32>(-incl.x, 1.0, -incl.y));
        let v = normalize(input.position);
        var r = reflect(v, n);
        r.y = abs(r.y);
        let fresnel = 0.06 + 0.9 * pow(1.0 - max(dot(-v, n), 0.0), 4.0);
        let ceu_aberto = smoothstep(0.55, 0.95, input.light.y);
        // Cor pela fundura: turquesa e transparente no raso, azul fechado no fundo.
        var prof = 0.5;
        if input.translucent {
            prof = smoothstep(0.0, 7.0, funda);
            cor = mix(cor * vec3<f32>(0.80, 1.25, 1.15), cor * vec3<f32>(0.32, 0.55, 0.88), prof);
        }
        cor = mix(cor * 0.85, gradiente_ceu(r), fresnel * ceu_aberto);
        // Faces das ondas viradas para o sol clareiam; as outras escurecem.
        cor *= 1.0 + clamp(dot(n.xz, frame.light_direction.xz) * 2.2, -0.22, 0.30) * ceu_aberto;
        // Risquinhos de sol na água.
        // Quebrado em cintilações, para o sol não virar uma mancha branca.
        let faisca = smoothstep(0.25, 0.85, sin(p.x * 9.0 + t * 3.0) * sin(p.y * 11.0 - t * 2.5));
        let brilho = pow(max(dot(r, frame.light_direction), 0.0), 900.0) * faisca * ceu_aberto * (1.0 - frame.rain) * sol;
        cor += lin(vec3<f32>(1.0, 0.85, 0.62)) * brilho * mix(0.25, 1.0, dia()) * 0.7;
        alfa = mix(mix(0.48, 0.80, prof), 0.95, fresnel);

        if frame.rain > 0.0 && frame.precipitation == 1u && input.light.y > 0.85 {
            cor += vec3<f32>(pingos(fract(p / 64.0) * 64.0) * 0.25 * frame.rain);
        }
        // Mar aberto: cristas brancas nas ondas.
        if mar > 0.0 && (frame.biome_key == 10u || frame.biome_key == 27u || frame.biome_key == 28u) {
            let crista = sin(p.x * 0.21 + t * 0.9 + sin(p.y * 0.13)) * sin(p.y * 0.17 - t * 0.7 + sin(p.x * 0.09));
            let renda = 0.5 + 0.5 * sin(p.x * 3.3 + sin(p.y * 2.9 + t)) * sin(p.y * 3.1);
            let branca = smoothstep(0.72, 0.95, crista) * smoothstep(0.55, 0.9, renda) * ceu_aberto;
            cor = mix(cor, lin(vec3<f32>(0.9, 0.95, 1.0)) * max(dia(), 0.15), branca * 0.55 * min(mar, 1.0));
        }
        // Bordas: água rasa clareia e faz ondinhas de espuma que vêm para a margem.
        if espuma && input.translucent {
            let fundo = funda;
            let raso = 1.0 - smoothstep(0.0, 1.6, fundo);
            cor = mix(cor, cor + lin(vec3<f32>(0.20, 0.55, 0.55)) * max(dia(), 0.2) * ceu_aberto, raso * 0.35);
            let onda = sin(fundo * 16.0 + t * 2.4 + sin(p.x * 1.9) + sin(p.y * 2.3));
            let linha = max(smoothstep(0.65, 0.95, onda) * (1.0 - smoothstep(0.15, 0.7, fundo)), 1.0 - smoothstep(0.02, 0.14, fundo));
            let branco = lin(vec3<f32>(0.93, 0.97, 1.0)) * max(dia(), 0.18);
            cor = mix(cor, branco, linha * 0.75);
            alfa = max(alfa, linha * 0.9);
        }
    }

    // A superfície vista por baixo: janela clara acima, ondulando.
    if agua_bonita && input.fluid == 1u && frame.eye_in == 1u && abs(input.normal.y) > 0.9 && input.position.y > 0.0 {
        let p = input.position.xz + frame.camera_position.xz;
        let acima = smoothstep(0.55, 0.85, normalize(input.position).y + causticas(p * 0.6) * 0.08);
        cor = mix(cor * vec3<f32>(0.55, 0.85, 1.0), cor + lin(vec3<f32>(0.35, 0.75, 0.85)) * max(dia(), 0.12), acima);
        cor += lin(vec3<f32>(0.5, 0.9, 1.0)) * causticas(p) * 0.12 * max(dia(), 0.15);
        alfa = mix(0.85, 0.5, acima);
    }

    let dist = length(input.position);
    // Debaixo d'água a distância come primeiro o vermelho e tudo azula.
    if frame.eye_in == 1u && mar > 0.0 {
        let passa = exp(-dist * vec3<f32>(0.060, 0.022, 0.014) * min(mar, 1.0));
        cor = cor * passa + lin(vec3<f32>(0.03, 0.30, 0.42)) * (1.0 - passa.g) * max(dia(), 0.15);
    }
    var final_cor = aplicar_neblina(cor, input.position, input.light.y);
    final_cor = ar_da_dimensao(final_cor, input.position);

    // Fachos de sol, de luar e debaixo d'água.
    if perfil > 0u && raios_volumetricos > 0.0 && sombras && frame.has_shadow != 0u && frame.dimension == 0 && frame.eye_in <= 1u {
        let rumo = max(dot(input.position / max(dist, 0.001), frame.light_direction), 0.0);
        let de_dia = max(dia(), crepusculo());
        // Espalha mais para a frente: forte contra o sol, quase nada de costas.
        let fase = 0.02 + 0.20 * rumo * rumo * rumo * rumo;
        var peso = fase * (0.35 + 0.65 * max(crepusculo(), manha()));
        var tom = mix(vec3<f32>(1.0, 0.88, 0.66), vec3<f32>(1.0, 0.60, 0.38), crepusculo());
        if de_dia < 0.5 {
            tom = vec3<f32>(0.45, 0.60, 0.95);
            peso = fase * 0.35 * (1.0 - 2.0 * de_dia);
        }
        // Dentro de casa ou na boca da caverna o facho continua aparecendo.
        peso *= (1.0 - frame.rain) * max(frame.eye_light_smooth.y, 0.45 * input.light.y) * raios_volumetricos;
        if frame.eye_in == 1u {
            tom = vec3<f32>(0.45, 0.90, 0.95);
            peso = (0.10 + 0.14 * rumo) * de_dia * frame.eye_light_smooth.y * raios_volumetricos * min(mar, 1.0);
        }
        // Só mede quando o efeito aparece.
        if peso > select(0.018, 0.008, perfil == 2u) {
            final_cor += lin(tom) * facho_volumetrico(input.position, input.screen) * peso;
        }
    }

    // Halos das luzes: aparecem no escuro, somem sob o sol.
    let escuridao = 1.0 - frame.eye_light_smooth.y * dia() * select(0.0, 1.0, frame.dimension == 0);
    let ha_luz = smoothstep(0.0, 0.3, max(input.light.x, frame.eye_light.x));
    if perfil > 0u && halos > 0.0 && frame.eye_in == 0u && escuridao * ha_luz > 0.1 {
        final_cor += halo_no_ar(input.position, input.screen) * escuridao * ha_luz * halos * 0.22;
    }

    return Surface(vec4<f32>(final_cor, alfa));
}
