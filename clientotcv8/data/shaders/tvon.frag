uniform float u_Time;
varying vec2 v_TexCoord;
uniform sampler2D u_Tex0;

float hash(vec2 p)
{
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void main(void)
{
  vec2 uv = v_TexCoord;
  float t = u_Time;
  vec3 orig = texture2D(u_Tex0, uv).xyz;

  if (t < 0.10) {
    gl_FragColor = vec4(0.0, 0.0, 0.0, 1.0);
    return;
  }

  if (t < 0.26) {
    float d = abs(uv.y - 0.5);
    float line = smoothstep(0.014, 0.0, d);
    float flicker = 0.7 + 0.3 * hash(vec2(t * 30.0, uv.x));
    gl_FragColor = vec4(vec3(line * flicker), 1.0);
    return;
  }

  float expandT = clamp((t - 0.26) / 0.38, 0.0, 1.0);
  expandT = expandT * expandT * (3.0 - 2.0 * expandT);
  float halfH = mix(0.006, 0.62, expandT);
  float vis = 1.0 - smoothstep(halfH, halfH + 0.03, abs(uv.y - 0.5));

  vec2 q = uv - 0.5;
  q *= mix(1.18, 1.0, expandT);
  vec2 suv = clamp(q + 0.5, 0.0, 1.0);

  vec3 img = texture2D(u_Tex0, suv).xyz;
  float n = hash(uv * 90.0 + vec2(t * 55.0, t * 17.0));
  vec3 noise = vec3(n);

  float fadeIn = clamp((t - 0.38) / 0.45, 0.0, 1.0);
  vec3 col = mix(noise * 0.42, img, fadeIn);

  col *= 0.82 + 0.18 * sin(uv.y * 920.0 + t * 14.0);
  col *= vec3(0.82, 1.0, 0.78);
  col *= 0.35 + 0.85 * 16.0 * uv.x * uv.y * (1.0 - uv.x) * (1.0 - uv.y);

  float flash = exp(-9.0 * abs(t - 0.52));
  col += vec3(flash * 0.4);

  col *= vis;

  float outp = clamp((t - 1.55) / 0.55, 0.0, 1.0);
  col = mix(col, orig, outp);

  gl_FragColor = vec4(col, 1.0);
}
