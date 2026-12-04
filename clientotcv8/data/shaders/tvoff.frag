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

  if (t < 0.18) {
    vec3 col = orig;
    col *= 0.82 + 0.18 * sin(uv.y * 920.0 + t * 20.0);
    col *= vec3(0.82, 1.0, 0.78);
    float n = hash(uv * 90.0 + vec2(t * 55.0, t * 17.0));
    col = mix(col, vec3(n), 0.25 + t);
    gl_FragColor = vec4(col, 1.0);
    return;
  }

  if (t < 0.55) {
    float collapseT = clamp((t - 0.18) / 0.37, 0.0, 1.0);
    collapseT = collapseT * collapseT * (3.0 - 2.0 * collapseT);
    float halfH = mix(0.62, 0.006, collapseT);
    float vis = 1.0 - smoothstep(halfH, halfH + 0.03, abs(uv.y - 0.5));

    vec2 q = uv - 0.5;
    q *= mix(1.0, 1.22, collapseT);
    vec2 suv = clamp(q + 0.5, 0.0, 1.0);
    vec3 col = texture2D(u_Tex0, suv).xyz;
    float n = hash(uv * 110.0 + vec2(t * 70.0, t * 9.0));
    col = mix(col, vec3(n), collapseT * 0.65);
    col *= vis;
    gl_FragColor = vec4(col, 1.0);
    return;
  }

  if (t < 0.78) {
    float d = abs(uv.y - 0.5);
    float line = smoothstep(0.016, 0.0, d);
    float flicker = 0.55 + 0.45 * hash(vec2(t * 40.0, uv.x));
    float fade = 1.0 - clamp((t - 0.62) / 0.16, 0.0, 1.0);
    gl_FragColor = vec4(vec3(line * flicker * fade), 1.0);
    return;
  }

  gl_FragColor = vec4(0.0, 0.0, 0.0, 1.0);
}
