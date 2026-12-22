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
    // Rajadas que atravessam o mundo, mais fortes na chuva.
    let rajada = 0.6 + 0.4 * sin(t * 0.45 + mundo.x * 0.07 + mundo.z * 0.05);
    let forca = forca_vento * rajada * (1.0 + frame.rain * 0.8 + frame.thunder * 0.7);
    let balanco = vec2<f32>(
        sin(t * 1.7 + mundo.x * 0.8 + mundo.z * 0.5) + 0.35 * sin(t * 4.1 + mundo.z * 1.7),
        sin(t * 1.3 + mundo.z * 0.9 + mundo.x * 0.4) + 0.35 * sin(t * 3.6 + mundo.x * 1.9),
    );
    // Folhas tremem pouco; plantas ficam presas no chão e dobram na ponta.
    var peso = 0.028;
    if m == 11u {
        peso = 0.09 * (1.0 - clamp(input.uv.y, 0.0, 1.0));
    }
    if m == 12u {
        peso = 0.09 * (2.0 - clamp(input.uv.y, 0.0, 1.0));
    }
    let empurra = balanco * peso * forca;
    p.x += empurra.x;
    p.z += empurra.y;
    return p;
}
