{
  "format": 1,
  "kind": "screen",
  "params": [
    {"default":1.0,"desc":"How far red and blue part from green toward the edges.","display":"Amount","max":5.0,"min":0.0,"name":"amount","type":"number"}
  ],
  "source": [
    "",
    "fn screen(in: ScreenInput) -> vec4<f32> {",
    "    let center = vec2<f32>(0.5, 0.5);",
    "",
    "    // Zoom and crop",
    "    let zoom = 1.25;",
    "    let uv = (in.uv - center) * zoom;",
    "",
    "    // Fisheye distortion",
    "    let strength = 0.35;",
    "    let distance = length(uv);",
    "    let warped_uv = center + uv * (1.0 + strength * distance * distance);",
    "",
    "    return mt_screen(warped_uv);",
    "}",
    ""
  ]
}
