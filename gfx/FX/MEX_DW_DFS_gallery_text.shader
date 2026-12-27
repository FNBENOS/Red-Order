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
 MainCode VertexGalleryText
 [[
  VS_OUTPUT main(const VS_INPUT v) {
   VS_OUTPUT o;
   // Scene: retract 0..0.30, turn 0.30..0.95, zoom 0.95..1.65.
   // Text settles during the last 0.30s of zoom; typing starts at 1.65s.
   float elapsed = max(Time - AnimationTime, 0.0);
   float reveal = smoothstep(1.35, 1.65, elapsed);
   float4 p = float4(v.vPosition, 1.0);
   p.x -= (1.0 - reveal) * 12.0;
   o.vPosition = mul(WorldViewProjectionMatrix, p);
   // Text sprites use the engine-composed text UVs, not packed frame offsets.
   o.uv = v.vTexCoord;
   // Preserve native button coordinates before the slide transform. Composed
   // text UVs can cover a cropped/padded render target, not the button bounds.
   o.localPixel = v.vPosition.xy;
   return o;
  }
 ]]
}
PixelShader = {
 Code
 [[
  float4 GalleryText(VS_OUTPUT v) {
   float elapsed = max(Time - AnimationTime, 0.0);
   float reveal = smoothstep(1.35, 1.65, elapsed);
   // Wrapping changes the composed target's extent. Recover native pixels
   // per UV from the quad instead of assuming its height equals the canvas.
   // Absolute derivatives also remove the native bottom-up vertex Y axis.
   float2 nativeStep = float2(abs(ddx(v.localPixel.x)), abs(ddy(v.localPixel.y)));
   float2 uvStep = float2(abs(ddx(v.uv.x)), abs(ddy(v.uv.y)));
   float2 pixel = v.uv * nativeStep / max(uvStep, float2(0.0000001, 0.0000001));
   // One native multiline text sprite: 4px horizontal / 6px vertical padding.
   // The font wraps the localized paragraph; only the reveal uses pixel rows.
   float row = floor(max(pixel.y - 6.0, 0.0) / 17.0);
   float readingOrder = row * 176.0 + max(pixel.x - 4.0, 0.0);
   float cursor = max(elapsed - 1.65, 0.0) * 760.0;
   float typed = step(readingOrder, cursor);
   float4 text = tex2D(ComposedText, v.uv) * Color;
   text.a *= typed * reveal;
   return text;
  }
 ]]
 MainCode PixelGalleryTextUp
 [[
  float4 main(VS_OUTPUT v) : PDX_COLOR { return GalleryText(v); }
 ]]
 MainCode PixelGalleryTextDisable
 [[
  float4 main(VS_OUTPUT v) : PDX_COLOR {
   float4 text = GalleryText(v);
   text.a *= Color.a;
   return text;
  }
 ]]
}
BlendState BlendState {
 BlendEnable = yes
 SourceBlend = "src_alpha"
 DestBlend = "inv_src_alpha"
}
Effect Up { VertexShader = "VertexGalleryText" PixelShader = "PixelGalleryTextUp" }
Effect Over { VertexShader = "VertexGalleryText" PixelShader = "PixelGalleryTextUp" }
Effect Down { VertexShader = "VertexGalleryText" PixelShader = "PixelGalleryTextUp" }
Effect Disable { VertexShader = "VertexGalleryText" PixelShader = "PixelGalleryTextDisable" }
