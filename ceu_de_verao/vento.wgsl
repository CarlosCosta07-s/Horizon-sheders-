// O mundo se mexe: folhas e plantas ao vento, ondas na água. As sombras acompanham.
override forca_vento: f32 = 1.0;
override ondas: bool = true;

fn vertex(input: VertexInput) -> vec3<f32> {
    var p = input.position;
    let m = input.material;
    // A maioria dos blocos não se mexe: sai logo.
    if input.fluid != 1u && (m < 10u || m > 12u) {
        return p;
    }
    let mundo = p + frame.camera_position;
    let t = frame.time;

    if input.fluid == 1u {
        let topo = fract(mundo.y);
        // Só a superfície da água sobe e desce.
        if ondas && topo > 0.85 && topo < 0.93 {
            p.y += (sin(mundo.x * 1.1 + t * 1.6) + sin(mundo.z * 1.4 - t * 1.2) - 2.0) * 0.022;
        }
        return p;
    }

    if forca_vento <= 0.0 || frame.dimension != 0 {
        return p;
    }
    // O vento sopra num rumo só: a planta se deita para lá e balança em volta disso.
    let rumo = vec2<f32>(0.87, 0.50);
    let onda = rajada(mundo.xz);
    let clima = 1.0 + frame.rain * 0.8 + frame.thunder * 0.7;
    let ao_longo = dot(mundo.xz, rumo);
    // Brisa que viaja pelo campo, para vizinhas se moverem quase juntas.
    let brisa = sin(t * 1.25 - ao_longo * 0.45) * 0.65 + sin(t * 2.3 - ao_longo * 0.9 + mundo.z * 0.6) * 0.35;
    let lado = sin(t * 1.7 + mundo.x * 0.7 - mundo.z * 0.9) * 0.35;
    let dobra = (0.30 + 0.45 * brisa + 1.1 * onda) * forca_vento * clima;
    let empurra = rumo * dobra + vec2<f32>(-rumo.y, rumo.x) * lado * forca_vento * (0.4 + onda) * clima;

    if m == 10u {
        // Folhas: a copa oscila devagar e treme de leve.
        let treme = sin(t * 4.6 + mundo.x * 2.1 + mundo.y * 2.7 + mundo.z * 1.9) * (0.25 + onda);
        p.x += empurra.x * 0.035;
        p.z += empurra.y * 0.035;
        p.y += treme * 0.012 * forca_vento * clima;
        return p;
    }
    // Plantas: raiz presa, a ponta dobra mais e abaixa um pouco ao deitar.
    var h = 1.0 - clamp(input.uv.y, 0.0, 1.0);
    if m == 12u {
        h += 1.0;
    }
    let peso = 0.085 * h * (0.6 + 0.4 * h);
    p.x += empurra.x * peso;
    p.z += empurra.y * peso;
    p.y -= dot(empurra, empurra) * peso * peso * 0.5;
    return p;
}
