Includes = { "buttonstate.fxh" }
PixelShader = {
 Samplers = {
  ComposedText = { Index = 0 MagFilter = "Linear" MinFilter = "Linear" MipFilter = "None" AddressU = "Clamp" AddressV = "Clamp" }
 }
}
VertexStruct VS_OUTPUT {
 float4 vPosition : PDX_POSITION;
 float2 uv : TEXCOORD0;
 float2 localPixel : TEXCOORD1;
}
VertexShader = {
 Code
 [[
  VS_OUTPUT MakeGalleryNameQuad(VS_INPUT v) {
   VS_OUTPUT o;
   o.vPosition = mul(WorldViewProjectionMatrix, float4(v.vPosition, 1.0));
   o.uv = v.vTexCoord;
   // Native text vertices are positive-up within the 440px composition quad.
   // Both ray pixels and source-row coordinates below are positive-down.
   o.localPixel = float2(v.vPosition.x, 440.0 - v.vPosition.y);
   return o;
  }
 ]]
}
PixelShader = {
 Code
 [[
  float GalleryNamePacket(float2 textOriginUV, float2 uvPerPixel) {
   float packet = 0.0;
   // Native composition centres the two 17px lines in the 440px surface.
   float rowTop = (440.0 - 2.0 * 17.0) * 0.5;
   // Seven equal-width M glyphs, centred in a 440px native text canvas.
   // Red is one, green is zero. The marker row never reaches the output.
   [unroll]
   for (int bit = 0; bit < 7; bit++) {
    float x = (440.0 - 7.0 * 13.0) * 0.5 + bit * 13.0;
    float3 marker = tex2D(ComposedText, textOriginUV + float2(x + 5.5, rowTop + 9.5) * uvPerPixel).rgb;
    marker += tex2D(ComposedText, textOriginUV + float2(x + 8.5, rowTop + 4.5) * uvPerPixel).rgb;
    packet += step(0.01, marker.r - marker.g) * pow(2.0, (float)bit);
   }
   return packet;
  }
  float4 DrawGalleryName(VS_OUTPUT v, int id) {
   // Preserve the native text UV direction and cropped render-target origin.
   // The derivative signs determine the source orientation, not an assumption
   // about the native vertex/texture Y conventions.
   float2 uvPerPixel = float2(ddx(v.uv.x) / ddx(v.localPixel.x),
                              ddy(v.uv.y) / ddy(v.localPixel.y));
   float2 textOriginUV = v.uv - v.localPixel * uvPerPixel;
   int code = (int)clamp(floor(GalleryNamePacket(textOriginUV, uvPerPixel) + 0.5), 0.0, 71.0);
   int pair = code % 9;
   int previous = pair / 3;
   int target = pair % 3;
   int transition = (code / 9) % 2;
   int sourceFocused = (code / 18) % 2;
   int overview = code / 36;
   float elapsed = max(Time - AnimationTime, 0.0);
   float retract = smoothstep(0.0, 0.30, elapsed);
   float ease = smoothstep(0.30, 0.95, elapsed);
   float zoom = smoothstep(0.95, 1.65, elapsed);
   float focus = transition * max(sourceFocused * (1.0 - retract), zoom * (1 - overview));
   float angle = lerp(previous - 1.0, target - 1.0, ease) * 0.65;
   float3 ro = float3(sin(angle) * 0.35 * focus, lerp(1.36, 1.55, focus), cos(angle) * 0.35 * focus);
   float3 forward = normalize(float3(sin(angle), -0.035, cos(angle)));
   float3 right = float3(cos(angle), 0.0, -sin(angle));
   float3 up = cross(forward, right);
   float2 pixel = v.localPixel;
   clip(min(min(pixel.x, 388.0 - pixel.x), min(pixel.y, 440.0 - pixel.y)));
   float2 screen = float2((pixel.x - 194.0) / 220.0, 1.0 - pixel.y / 220.0);
   screen.x -= 0.42 * focus;
   float tangent = lerp(0.753554051, 0.65, focus);
   float3 rd = normalize(forward + (right * screen.x + up * screen.y) * tangent);
   float a = (id - 1.0) * 0.65;
   float3 horizontal = float3(cos(a), 0.0, -sin(a));
   float3 normal = float3(sin(a), 0.0, cos(a));
   float3 centre = float3(sin(a) * 3.25, 1.55, cos(a) * 3.25);
   float denominator = dot(rd, normal);
   if (abs(denominator) < 0.00001) { clip(-1); return float4(0,0,0,0); }
   float hitT = dot(centre - ro, normal) / denominator;
   float3 relative = ro + rd * hitT - centre;
   float2 hit = float2(dot(relative, horizontal), relative.y);
   if (hitT <= 0.001 || abs(hit.x) >= 0.66 || hit.y <= -1.0 || hit.y >= -0.75)
    { clip(-1); return float4(0,0,0,0); }
   // Do not draw a label through a closer portrait frame.
   [unroll]
   for (int other = 0; other < 3; other++) {
    float b = (other - 1.0) * 0.65;
    float3 n = float3(sin(b), 0.0, cos(b));
    float3 h = float3(cos(b), 0.0, -sin(b));
    float3 c = float3(sin(b) * 3.25, 1.55, cos(b) * 3.25);
    float denom = dot(rd, n);
    if (other != id && abs(denom) > 0.00001) {
     float t = dot(c - ro, n) / denom;
     float3 q = ro + rd * t - c;
     if (t > 0.001 && t < hitT && abs(dot(q,h)) < 0.74 && abs(q.y) < 1.07)
      { clip(-1); return float4(0,0,0,0); }
    }
   }
   float2 plaque = float2(hit.x / 1.32 + 0.5, (-0.75 - hit.y) / 0.25);
   // The second native line contains the name. Crop out the metadata line.
   float rowTop = (440.0 - 2.0 * 17.0) * 0.5;
   float2 nameScale = float2(id == 0 ? 0.78 : (id == 1 ? 0.79 : 0.94), 1.5);
   float2 namePixel = float2(220.0, rowTop + 25.0)
                    + (plaque - 0.5) * float2(192.0, 32.0) / nameScale;
   if (namePixel.y < rowTop + 17.0 || namePixel.y >= rowTop + 34.0) { clip(-1); return float4(0,0,0,0); }
   float4 glyph = tex2D(ComposedText, textOriginUV + namePixel * uvPerPixel);
   // Native composition can have opaque black clear pixels. Reconstruct the
   // white glyph coverage so that background and black outline are transparent.
   float coverage = saturate(max(glyph.r, max(glyph.g, glyph.b)));
   clip(coverage - 0.001);
   float shade = (0.86 + 0.14 * cos(a - angle))
                 * (1.0 - focus * 0.65 * (1.0 - smoothstep(0.35, 0.55, pixel.x / 388.0)));
   return float4(float3(0.78, 0.84, 0.73) * shade, coverage * Color.a);
  }
 ]]
}

