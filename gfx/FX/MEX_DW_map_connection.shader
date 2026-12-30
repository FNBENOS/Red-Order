Includes = {
	"buttonstate.fxh"
}

PixelShader =
{
	Samplers =
	{
		TextureOne =
		{
			Index = 0
			MagFilter = "Point"
			MinFilter = "Point"
			MipFilter = "None"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		TextureTwo =
		{
			Index = 1
			MagFilter = "Point"
			MinFilter = "Point"
			MipFilter = "None"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
	}
}


VertexStruct VS_OUTPUT
{
    float4  vPosition : PDX_POSITION;
    float2  vLineCoord : TEXCOORD0;
    float   vStyle : TEXCOORD1;
    float   vLength : TEXCOORD2;
};



VertexShader =
{
	MainCode VertexShader
	[[
		VS_OUTPUT main(const VS_INPUT v ) {
			VS_OUTPUT Out;

			// Packed frame layout:
			// style * 32768 + diagonal * 16384 + x_length * 64 + y_length.
			// Length fields are in ten-pixel units. The GUI anchors this small
			// resource at the connection's upper-left bound; this shader replaces
			// that point with a narrow quad running between the actual endpoints.
			float packed = floor(NextOffset.x * 2.f + 0.5f);
			float style = floor(packed / 32768.f);
			float geometry = mod(packed, 32768.f);
			float diagonal = floor(geometry / 16384.f);
			geometry = mod(geometry, 16384.f);
			float xDiff = floor(geometry / 64.f) * 10.f;
			float yDiff = mod(geometry, 64.f) * 10.f;

			// GUI Y increases down-screen, while local shader Y displacement uses
			// the opposite sign (the same convention as the traversal shader).
			float2 lineStart = float2(0.f, 0.f);
			float2 lineEnd = float2(xDiff, -yDiff);
			if (diagonal > 0.5f) {
				lineStart = float2(xDiff, 0.f);
				lineEnd = float2(0.f, -yDiff);
			}

			float2 lineVector = lineEnd - lineStart;
			float lineLength = max(length(lineVector), 1.f);
			float2 lineDirection = lineVector / lineLength;
			float2 perpendicular = float2(-lineDirection.y, lineDirection.x);
			// Contain the irregular corridor band; ordinary links stay narrow.
			float halfWidth = style >= 32.f ? 24.f : 7.f;
			// Native V is 1 at the bottom and 0 at the top. Invert it to
			// preserve winding and cover both sides regardless of quad Y scaling.
			float across = (1.f - v.vTexCoord.y * 2.f) * halfWidth;
			float along = v.vPosition.x / 32.f;
			float2 localPosition = float2(0.f,32.f)
			                     + lerp(lineStart, lineEnd, along) + perpendicular * across;

			Out.vPosition = mul(WorldViewProjectionMatrix, float4(localPosition, v.vPosition.z, 1.f));
			Out.vLineCoord = float2(along * lineLength, across);
			Out.vStyle = style;
			Out.vLength = lineLength;
		
			return Out;
		}
		
	]]
}

PixelShader =
{
	MainCode PixelTexture
	[[
		float CorridorNoise(float x) {
			float cell = floor(x);
			float t = frac(x);
			t = t*t*(3.f-2.f*t);
			float a = frac(sin(cell*127.1f+19.7f)*43758.5453f);
			float b = frac(sin((cell+1.f)*127.1f+19.7f)*43758.5453f);
			return lerp(a,b,t);
		}
		
		float4 main( VS_OUTPUT v ) : PDX_COLOR
		{
			float style = floor(v.vStyle + 0.5f);
			float drugCorridor = 0.f;
			if (style >= 32.f) {
				drugCorridor = 1.f;
				style -= 32.f;
			}

			float3 lineColor = float3(0.349f, 0.780f, 0.760f);
			float lineAlpha = 0.6f;
			float lineWidth = 2.5f;
			float arrowBias = 0.5f;

			if (style == 1.f || style == 17.f || style == 18.f) {
				lineColor = float3(0.086f, 0.729f, 0.129f);
				lineAlpha = 0.8f;
			}
			else if (style == 2.f) {
				lineColor = float3(0.698f, 0.788f, 0.760f);
				lineAlpha = 1.f;
				lineWidth = 3.5f;
			}
			else if (style == 3.f) {
				lineColor = float3(0.698f, 0.788f, 0.760f);
			}
			else if (style >= 4.f && style <= 9.f) {
				lineColor = float3(0.878f, 0.509f, 0.509f);
				if (style <= 6.f) {
					lineAlpha = 1.f;
					lineWidth = 3.5f;
				}
				if (style == 4.f || style == 7.f) arrowBias = 1.f;
				if (style == 5.f || style == 8.f) arrowBias = 0.f;
			}
			else if (style >= 10.f && style <= 15.f) {
				lineColor = float3(0.588f, 0.451f, 0.318f);
				if (style == 14.f || style == 15.f) {
					lineColor = float3(0.698f, 0.553f, 0.420f);
				}
				// Preserve the old arrow_bold_2 resource's red tint.
				if (style == 11.f) lineColor = float3(0.878f, 0.509f, 0.509f);
				if (style <= 12.f) {
					lineAlpha = 1.f;
					lineWidth = 3.5f;
				}
				if (style == 10.f || style == 13.f) arrowBias = 1.f;
				if (style == 11.f || style == 14.f) arrowBias = 0.f;
			}
			else if (style == 16.f) {
				lineAlpha = 1.f;
				lineWidth = 3.5f;
			}
			float gap = 10.f;
			float dist = abs(v.vLineCoord.y);

			float4 toRet = float4(lineColor, 1.f);
			float pointDist = v.vLineCoord.x + (arrowBias - 0.5f) * 2.5f * dist;
			float modVal = mod(pointDist, gap);

			float gapSize = gap / 2.f;

			float theMin = max(modVal, gapSize - modVal);
			float sat = saturate(theMin / gapSize);
			sat = pow(sat, 10);
			toRet = float4(toRet.r * sat, toRet.g * sat, toRet.b * sat, 1);
	

            float intensity = saturate((lineWidth - dist) / 1.4f);
            float shadowIntensity = saturate((lineWidth + 1.5f - dist) / 1.4f);

            toRet.a *= intensity;

            float4 black = float4(0, 0, 0, 1);
			black.a *= shadowIntensity;
			
			float3 mixed = toRet.rgb * toRet.a + black.rgb * (1 - toRet.a) * black.a;
			float4 baseConnection = float4(mixed.r, mixed.g, mixed.b, lineAlpha * (toRet.a + (1 - toRet.a) * black.a));

			if (drugCorridor > 0.5f) {
				float along = v.vLineCoord.x;
				float pixelSize = length(float2(ddx(v.vLineCoord.y),ddy(v.vLineCoord.y)));
				float growth = clamp(pixelSize,1.f,2.f);
				float across = v.vLineCoord.y/growth;
				float aa = clamp(pixelSize/growth*0.5f,0.35f,0.8f);
				// Independent, non-periodic edges form a corridor, not a pair of strands.
				float endDistance = max(min(along,v.vLength-along),0.f);
				float flare = (1.f-smoothstep(0.f,22.f,endDistance))*1.8f;
				float upper = 5.2f+2.f*CorridorNoise(along*0.036f)
				            + 0.5f*CorridorNoise(along*0.19f+31.f)+flare;
				float lower = 5.4f+1.8f*CorridorNoise(along*0.041f+83.f)
				            + 0.5f*CorridorNoise(along*0.17f+17.f)+flare;
				float edgeDistance = max(across-upper,-across-lower);
				float band = 1.f-smoothstep(-aa,aa,edgeDistance);
				float shadow = 1.f-smoothstep(0.9f-aa,0.9f+aa,edgeDistance);
				// Stencilled diagonal hatching; fade detail before it aliases at low zoom.
				float hatchPhase = (along/growth+across)/10.f;
				float hatchFootprint = abs(ddx(hatchPhase))+abs(ddy(hatchPhase));
				float hatch = 1.f-smoothstep(0.09f,0.09f+max(hatchFootprint*0.5f,0.035f),abs(frac(hatchPhase)-0.5f));
				hatch *= 1.f-smoothstep(0.4f,0.8f,hatchFootprint);
				float lane = smoothstep((lineWidth+0.8f)/growth,(lineWidth+2.3f)/growth,abs(across));
				float wear = 0.72f+0.28f*CorridorNoise(along*0.095f+151.f);
				float seed = v.vLength*0.013f;
				float streakDistance = abs(frac(along/720.f-Time*0.25f+seed+0.5f)-0.5f);
				float counterDistance = abs(frac(-along/870.f-Time*(1.1f/6.f)+seed+0.93f)-0.5f);
				// Rounded pulses fade equally ahead of and behind their centres.
				float streak = exp(-pow(streakDistance/(0.14f/6.f),2.f))
				             * (1.f-smoothstep(0.35f,0.49f,streakDistance));
				float counterStreak = exp(-pow(counterDistance/(0.14f/6.f),2.f))
				                    * (1.f-smoothstep(0.35f,0.49f,counterDistance));
				float surge = 1.f-(1.f-streak)*(1.f-counterStreak*0.55f);
				float nodePulse = (1.f-smoothstep(0.f,30.f,endDistance))
				                * smoothstep(0.35f,0.90f,CorridorNoise(Time*1.8f+seed+107.f));
				float activity = saturate(surge+nodePulse*0.40f);
				float fillAlpha = band*0.29f*(0.30f+0.70f*lane)*wear;
				float edgeInk = 1.f-smoothstep(0.35f,0.35f+aa,abs(edgeDistance));
				float inkAlpha = max(fillAlpha,edgeInk*0.40f)*band;
				// Keep the moving glow symmetric; the static corridor alone has ragged edges.
				float pulseCoverage = exp(-across*across/32.f)
				                    * (1.f-smoothstep(8.f+flare,10.f+flare,abs(across)));
				float pulseAlpha = pulseCoverage*activity*0.78f;
				float animatedAlpha = pulseAlpha+inkAlpha*(1.f-pulseAlpha);
				float3 red = (float3(1.f,0.64f,0.64f)*pulseAlpha
				            + float3(0.78f,0.35f,0.39f)*inkAlpha*(1.f-pulseAlpha))/max(animatedAlpha,0.001f);
				inkAlpha = animatedAlpha;
				float shadowAlpha = saturate(shadow-band)*0.85f+band*0.12f;
				float corridorAlpha = inkAlpha+shadowAlpha*(1.f-inkAlpha);
				float3 corridorColour = (red*inkAlpha+float3(0.10f,0.025f,0.035f)*shadowAlpha*(1.f-inkAlpha))/max(corridorAlpha,0.001f);
				// Fixed black diagonal ink crosses the band, including passing pulses.
				float hatchAlpha = hatch*band*0.60f;
				float hatchedAlpha = hatchAlpha+corridorAlpha*(1.f-hatchAlpha);
				corridorColour = corridorColour*corridorAlpha*(1.f-hatchAlpha)/max(hatchedAlpha,0.001f);
				corridorAlpha = hatchedAlpha;
				// Always put the unchanged connection on top, with a quiet central lane.
				float combinedAlpha = baseConnection.a+corridorAlpha*(1.f-baseConnection.a);
				float3 combinedColour = (baseConnection.rgb*baseConnection.a
				                       + corridorColour*corridorAlpha*(1.f-baseConnection.a))/max(combinedAlpha,0.001f);
				return float4(combinedColour,combinedAlpha);
			}

			return baseConnection;
		}
	]]
}


BlendState BlendState
{
	BlendEnable = yes
	SourceBlend = "SRC_ALPHA"
	DestBlend = "INV_SRC_ALPHA"
}


RasterizerState ConnectionRasterizer
{
	CullMode = "CULL_NONE"
}

Effect Up
{
	VertexShader = "VertexShader"
	PixelShader = "PixelTexture"
	RasterizerState = "ConnectionRasterizer"
}

Effect Down
{
	VertexShader = "VertexShader"
	PixelShader = "PixelTexture"
	RasterizerState = "ConnectionRasterizer"
}

Effect Over { VertexShader = "VertexShader" PixelShader = "PixelTexture" RasterizerState = "ConnectionRasterizer" }
Effect Disable { VertexShader = "VertexShader" PixelShader = "PixelTexture" RasterizerState = "ConnectionRasterizer" }

