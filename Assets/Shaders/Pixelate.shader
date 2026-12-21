{
  "format": 1,
  "kind": "screen",
  "params": [
    {
      "name": "size",
      "display": "Pixel Size",
      "desc": "How many screen pixels make one big pixel.",
      "type": "number",
      "default": 6,
      "min": 1,
      "max": 64
    },
    {
      "name": "levels",
      "display": "Color Levels",
      "desc": "Steps of each color; 0 keeps them all.",
      "type": "number",
      "default": 0,
      "min": 0,
      "max": 32
    }
  ],
  "source": [
    "fn screen(in: ScreenInput) -> vec4<f32> {",
    "    let size = max(in.params.size, 1.0);",
    "    // Every pixel of a block takes the block's middle.",
    "    let middle = (floor(in.pixel / size) + 0.5) * size;",
    "    var color = mt_screen(middle * globals.inv_resolution);",
    "    if in.params.levels >= 2.0 {",
    "        let steps = in.params.levels - 1.0;",
    "        color = vec4<f32>(floor(color.rgb * steps + 0.5) / steps, color.a);",
    "    }",
    "    return color;",
    "}"
  ]
}
