Includes = { "MEX_DW_DFS_gallery_name.fxh" }
VertexShader = {
 MainCode VertexGalleryName
 [[
  VS_OUTPUT main(const VS_INPUT v) { return MakeGalleryNameQuad(v); }
 ]]
}
PixelShader = {
 MainCode PixelGalleryNameUp
 [[
  float4 main(VS_OUTPUT v) : PDX_COLOR { return DrawGalleryName(v, 1); }
 ]]
 MainCode PixelGalleryNameDisable
 [[
  float4 main(VS_OUTPUT v) : PDX_COLOR {
   float4 glyph = DrawGalleryName(v, 1);
   glyph.a *= Color.a;
   return glyph;
  }
 ]]
}
BlendState GalleryNameBlend {
 BlendEnable = yes
 SourceBlend = "src_alpha"
 DestBlend = "inv_src_alpha"
}
Effect Up { VertexShader = "VertexGalleryName" PixelShader = "PixelGalleryNameUp" BlendState = "GalleryNameBlend" }
Effect Over { VertexShader = "VertexGalleryName" PixelShader = "PixelGalleryNameUp" BlendState = "GalleryNameBlend" }
Effect Down { VertexShader = "VertexGalleryName" PixelShader = "PixelGalleryNameUp" BlendState = "GalleryNameBlend" }
Effect Disable { VertexShader = "VertexGalleryName" PixelShader = "PixelGalleryNameDisable" BlendState = "GalleryNameBlend" }

