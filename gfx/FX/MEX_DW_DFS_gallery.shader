Includes = { "buttonstate.fxh" "sprite_animation.fxh" }

PixelShader = {
 Samplers = {
  BaseTexture = { Index = 0 MagFilter = "Linear" MinFilter = "Linear" MipFilter = "None" AddressU = "Clamp" AddressV = "Clamp" }
  PortraitLeft = { Index = 1 MagFilter = "Linear" MinFilter = "Linear" MipFilter = "None" AddressU = "Clamp" AddressV = "Clamp" }
  PortraitCentre = { Index = 2 MagFilter = "Linear" MinFilter = "Linear" MipFilter = "None" AddressU = "Clamp" AddressV = "Clamp" }
  PortraitRight = { Index = 3 MagFilter = "Linear" MinFilter = "Linear" MipFilter = "None" AddressU = "Clamp" AddressV = "Clamp" }
  MexicanFlag = { Index = 4 MagFilter = "Linear" MinFilter = "Linear" MipFilter = "None" AddressU = "Clamp" AddressV = "Clamp" }
 }
}
VertexStruct VS_OUTPUT {
 float4 vPosition : PDX_POSITION;
 float2 uv : TEXCOORD0;
 float payload : TEXCOORD1;
}
VertexShader = {
 MainCode VertexGallery
 [[
  VS_OUTPUT main(const VS_INPUT v) {
   VS_OUTPUT o;
   o.vPosition = mul(WorldViewProjectionMatrix, float4(v.vPosition, 1.0));
   o.uv = v.vTexCoord;
   o.payload = NextOffset.x;
   return o;
  }
 ]]
}
PixelShader = {
 Code
 [[
  float GalleryBox(float3 p, float3 d, float3 extent, out float face) {
   float3 safe = float3(abs(d.x) < 0.00001 ? 0.00001 : d.x,
                        abs(d.y) < 0.00001 ? 0.00001 : d.y,
                        abs(d.z) < 0.00001 ? 0.00001 : d.z);
   float3 a = (-extent - p) / safe;
   float3 b = (extent - p) / safe;
   float3 low = min(a, b), high = max(a, b);
   float nearT = max(low.x, max(low.y, low.z));
   float farT = min(high.x, min(high.y, high.z));
   face = abs(nearT - low.y) < 0.0001 ? 1.0 : 0.0;
   if (farT < max(nearT, 0.001)) return 1000.0;
   return nearT > 0.001 ? nearT : farT;
  }
  float GalleryWoodBeam(float3 p, float3 d, float3 start, float3 end, float2 width,
                        out float3 surfaceNormal, out float3 woodColour) {
   float3 axisY = normalize(end - start);
   float3 axisX = normalize(cross(axisY, float3(0,0,1)));
   float3 axisZ = cross(axisX, axisY);
   float3 relative = p - (start + end) * 0.5;
   float3 localP = float3(dot(relative,axisX), dot(relative,axisY), dot(relative,axisZ));
   float3 localD = float3(dot(d,axisX), dot(d,axisY), dot(d,axisZ));
   float3 extent = float3(width.x, length(end-start)*0.5, width.y);
   float face;
   float t = GalleryBox(localP, localD, extent, face);
   float3 hit = localP + localD * t;
   float3 edge = abs(hit) / extent;
   float3 n = edge.x > max(edge.y,edge.z) ? float3(sign(hit.x),0,0)
             : (edge.y > edge.z ? float3(0,sign(hit.y),0) : float3(0,0,sign(hit.z)));
   surfaceNormal = axisX*n.x + axisY*n.y + axisZ*n.z;
   float grain = sin(hit.x*95.0 + hit.z*71.0 + sin(hit.y*7.0)*0.8);
   float band = sin(hit.x*32.0 + hit.z*24.0 + hit.y*0.7);
   woodColour = lerp(float3(0.16,0.070,0.027), float3(0.38,0.205,0.083),
                     saturate(0.55 + grain*0.10 + band*0.20));
   woodColour *= 0.85 + 0.15*abs(n.z);
   return t;
  }
  float2 GallerySeamIntegral(float2 p) {
   return floor(p) * 0.008 + min(frac(p), 0.008);
  }
  float3 GalleryLighting(float3 surface, float3 surfaceNormal, float angle, float focus) {
   float3 light = float3(0.43, 0.46, 0.48);
   [unroll]
   for (int lamp = 0; lamp < 3; lamp++) {
    float a = (lamp - 1.0) * 0.65;
    float3 radial = float3(sin(a), 0.0, cos(a));
    float3 position = radial * 2.90 + float3(0.0, 3.55, 0.0);
    float3 delta = surface - position;
    float distanceSquared = dot(delta, delta);
    float3 direction = delta * rsqrt(max(distanceSquared, 0.001));
    float cone = smoothstep(0.66, 0.93, dot(direction, normalize(radial * 0.35 + float3(0.0, -2.15, 0.0))));
    float selected = exp(-18.0 * (a - angle) * (a - angle));
    float strength = 0.85 + (0.40 + 0.45 * focus) * selected;
    float diffuse = 0.30 + 0.70 * saturate(dot(surfaceNormal, -direction));
    light += float3(1.0, 0.84, 0.63) * (cone * diffuse * strength / (1.0 + 0.13 * distanceSquared));
   }
   return light;
  }
  float GalleryEllipseDistance(float2 p, float2 radius) {
   return abs(length(p / radius) - 1.0) * min(radius.x, radius.y);
  }
  float4 GalleryBadgeSwag(float2 hit, float aa) {
   float x = abs(hit.x);
   float4 decoration = float4(0,0,0,0);
   // Mirrored fabric swags sag between the central badge and frame corners.
   float t = saturate((x - 0.10) / 0.64);
   float sway = 0.008 * sin(Time*0.8 + t*4.0) * sin(t*3.141593);
   float centreY = 1.17 - 0.10*sin(t*3.141593) + 0.03*t + sway;
   float slope = (-0.3141593*cos(t*3.141593)+0.03) / 0.64;
   float ribbonY = (hit.y-centreY) * rsqrt(1.0+slope*slope);
   float ribbonDistance = max(abs(ribbonY)-0.047, max(0.10-x,x-0.74));
   float ribbon = 1.0-smoothstep(-aa,aa,ribbonDistance);
   float fold = 0.65 + 0.22*cos(ribbonY*48.0) + 0.13*sin(t*22.0);
   float3 fabric = float3(0.055,0.17,0.12) * fold;
   float trim = 1.0-smoothstep(0.003-aa,0.003+aa,abs(abs(ribbonY)-0.037));
   fabric = lerp(fabric,float3(0.48,0.36,0.15),trim);
   decoration = float4(fabric,ribbon);
   // Long folded tails end in a shallow swallowtail notch beside each corner.
   float tailT = saturate((1.20-hit.y)/0.28);
   float tailX = 0.735 + 0.027*sin(tailT*3.141593);
   float tailWidth = 0.032 + 0.010*tailT;
   float tailDistance = max(abs(x-tailX)-tailWidth,max(hit.y-1.20,0.92-hit.y));
   tailDistance = max(tailDistance, 0.942-hit.y-abs(x-tailX)*0.65);
   float tail = 1.0-smoothstep(-aa,aa,tailDistance);
   float tailFold = 0.58+0.30*cos((x-tailX)*65.0)+0.12*sin(tailT*9.0);
   float3 tailColour = float3(0.055,0.17,0.12)*tailFold;
   float tailTrim = 1.0-smoothstep(0.003-aa,0.003+aa,abs(abs(x-tailX)-tailWidth+0.007));
   tailColour = lerp(tailColour,float3(0.48,0.36,0.15),tailTrim);
   float combined = tail+decoration.a*(1.0-tail);
   decoration.rgb = (tailColour*tail+decoration.rgb*decoration.a*(1.0-tail))/max(combined,0.0001);
   decoration.a = combined;
   // An open-topped U of paired laurel branches cradles the insignia.
   float2 polar = float2(x/0.37,(1.40-hit.y)/0.29);
   float theta = atan2(polar.x,polar.y);
   float stemDistance = abs(length(polar)-1.0)*0.29;
   float stem = (1.0-smoothstep(0.012-aa,0.012+aa,stemDistance)) * (1.0-smoothstep(2.35,2.48,theta));
   float leafIndex = clamp(floor(theta/0.22+0.5),1.0,10.0);
   float leafAngle = leafIndex*0.22;
   float2 root = float2(0.37*sin(leafAngle),1.40-0.29*cos(leafAngle));
   float2 tangent = normalize(float2(0.37*cos(leafAngle),0.29*sin(leafAngle)));
   float2 outward = float2(tangent.y,-tangent.x);
   float alternate = frac(leafIndex*0.5) < 0.25 ? -1.0 : 1.0;
   float2 axis = normalize(tangent*0.60+outward*alternate*0.80);
   float2 delta = float2(x,hit.y)-root-axis*0.018;
   float2 leaf = float2(dot(delta,axis),dot(delta,float2(-axis.y,axis.x)));
   float leafDistance = (leaf.x*leaf.x/(0.047*0.047)+abs(leaf.y)/0.018-1.0)*0.018;
   float leafCoverage = 1.0-smoothstep(-aa,aa,leafDistance);
   float vein = 1.0-smoothstep(0.0015-aa,0.0015+aa,abs(leaf.y));
   float sheen = saturate(0.62+leaf.y*15.0+leaf.x*3.0);
   float3 gold = lerp(float3(0.29,0.20,0.075),float3(0.72,0.57,0.29),sheen);
   gold *= 1.0-vein*0.25;
   // Keep the continuous branch bright; leaf-cell shading must not break it up.
   gold = lerp(float3(0.55,0.41,0.18),gold,leafCoverage);
   float laurel = max(stem,leafCoverage);
   combined = laurel+decoration.a*(1.0-laurel);
   decoration.rgb = (gold*laurel+decoration.rgb*decoration.a*(1.0-laurel))/max(combined,0.0001);
   decoration.a = combined;
   // A gilt mounting neck overlaps the frame rail, wreath root and ribbon knot.
   float neckDistance = max(x-0.035,max(0.995-hit.y,hit.y-1.16));
   float2 knot = float2(hit.x/0.11,(hit.y-1.115)/0.052);
   float knotDistance = (length(knot)-1.0)*0.052;
   float mount = 1.0-smoothstep(-aa,aa,min(neckDistance,knotDistance));
   float mountingRim = 1.0-smoothstep(0.004-aa,0.004+aa,abs(knotDistance+0.007));
   float flute = 0.78+0.22*cos(hit.x*130.0);
   float3 mountColour = lerp(float3(0.43,0.30,0.12)*flute,float3(0.72,0.57,0.29),mountingRim);
   combined = mount+decoration.a*(1.0-mount);
   decoration.rgb = (mountColour*mount+decoration.rgb*decoration.a*(1.0-mount))/max(combined,0.0001);
   decoration.a = combined;
   return decoration;
  }
  float3 GalleryFrameOrnament(float2 hit, float aa, float3 baseColour, int style) {
   // Ornament is confined to the existing mat, not the photograph or plaque.
   if ((abs(hit.x) < 0.58 && hit.y > -0.65 && hit.y < 0.91)
       || (abs(hit.x) < 0.66 && hit.y > -1.0 && hit.y < -0.75)) return baseColour;
   float2 p = hit - float2(0.0, 0.13);
   float2 q = abs(p);
   float innerRule = abs(max(q.x - 0.597, q.y - 0.797));
   float outerRule = abs(max(q.x - 0.672, q.y - 0.866));
   float inkDistance = min(innerRule, outerRule);
   // Rounded corner cartouches with nested curls and a central pearl.
   float2 corner = float2(0.68, 0.87) - q;
   if (corner.x >= 0.0 && corner.x < 0.135 && corner.y >= 0.0 && corner.y < 0.135) {
    float2 curl = corner - float2(0.10, 0.10);
    if (curl.x < 0.0 || curl.y < 0.0) {
     inkDistance = min(inkDistance, abs(length(curl) - 0.080));
     inkDistance = min(inkDistance, abs(length(curl) - 0.056));
    }
    inkDistance = min(inkDistance, abs(length(corner - float2(0.055,0.055)) - 0.019));
    inkDistance = min(inkDistance, length(corner - float2(0.055,0.055)) - 0.007);
   }
   // Alternating curved leaves on a gently meandering stem, with pearl spacers.
   if (q.x > 0.603 && q.x < 0.661 && abs(p.y) < 0.70) {
    float period = 0.20 + 0.025 * style;
    float cell = floor((p.y + 0.70) / period);
    float repeatY = frac((p.y + 0.70) / period) * period - period * 0.5;
    float handedness = frac(cell * 0.5) < 0.25 ? -1.0 : 1.0;
    float stem = 0.633 + 0.008 * sin(p.y * 22.0 + style);
    inkDistance = min(inkDistance, abs(q.x - stem));
    float2 leaf = float2((q.x - 0.633) * handedness, repeatY);
    float2 rotated = float2(leaf.x * 0.8 - leaf.y * 0.6, leaf.x * 0.6 + leaf.y * 0.8);
    inkDistance = min(inkDistance, GalleryEllipseDistance(rotated - float2(0.010,0.0), float2(0.013,0.041)));
    inkDistance = min(inkDistance, length(float2(q.x - 0.633, repeatY - period * 0.40)) - 0.006);
   }
   // Oval central jewel, scalloped rosette and paired scrolls in the head rail.
   float2 crest = float2(abs(hit.x), hit.y);
   if (crest.x < 0.30 && hit.y > 0.925 && hit.y < 1.005) {
    float2 jewel = float2(hit.x, hit.y - 0.965);
    inkDistance = min(inkDistance, GalleryEllipseDistance(jewel, float2(0.022,0.027)));
    float2 petal = jewel / float2(1.5,1.0);
    float scallop = 0.029 + 0.005 * cos(atan2(petal.y, petal.x) * (6.0 + 2.0 * style));
    inkDistance = min(inkDistance, abs(length(petal) - scallop));
    float2 scroll = crest - float2(0.103,0.965);
    inkDistance = min(inkDistance, GalleryEllipseDistance(scroll, float2(0.052,0.026)));
    if (scroll.x > -0.015) inkDistance = min(inkDistance, GalleryEllipseDistance(scroll - float2(0.014,0.0), float2(0.020,0.014)));
    float2 tip = crest - float2(0.205,0.965);
    inkDistance = min(inkDistance, GalleryEllipseDistance(tip, float2(0.044,0.016)));
   }
   float coverage = 1.0 - smoothstep(0.0045 - aa, 0.0045 + aa, inkDistance);
   float highlight = saturate(0.62 + hit.y * 0.18 - hit.x * 0.10);
   float3 brass = lerp(float3(0.30,0.235,0.13), float3(0.73,0.60,0.35), highlight);
   return lerp(baseColour, brass, coverage);
  }
  float3 GalleryFlagWave(float2 p, float handedness, float phase) {
   float u = saturate((0.90 - p.y) / 1.80);
   float q = 16.0 * p.x - Time * 0.9 + phase;
   float r = 28.0 * p.x + 3.0 * p.y - Time * 1.3 + phase;
   float sq = sin(q), cq = cos(q), sr = sin(r), cr = cos(r);
   float z = u * u * (0.040 * sq + 0.012 * sr);
   float dx = u * u * (0.640 * cq + 0.336 * cr);
   float dy = -2.0 * u / 1.80 * (0.040 * sq + 0.012 * sr) + u * u * 0.036 * cr;
   return float3(z, dx, dy);
  }
  float4 DrawGallery(float2 nativeUV, float payload) {
   // The 512px insignia atlas at scale 0.859375 keeps the 440px scene quad.
   float2 uv = nativeUV * float2(440.0 / 388.0, 1.0);
   if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y >= 1.0) return float4(0,0,0,0);
   // pair + 9*transition + 18*sourceFocused. Opening is an unzoomed gallery.
   // Float mod can produce 2.999999 at pair=3 (centre -> left), yielding
   // source=0 and destination almost 3. Decode discrete fields as integers.
    int code = (int)clamp(floor(payload + 0.5) - 1.0, 0.0, 71.0);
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
   float3 forward = float3(sin(angle), -0.035, cos(angle));
   forward = normalize(forward);
   float3 right = float3(cos(angle), 0.0, -sin(angle));
   float3 up = cross(forward, right);
   float2 screen = float2((uv.x * 2.0 - 1.0) * (388.0 / 440.0), 1.0 - uv.y * 2.0);
   // Off-axis projection places the selected frame on the right, without
   // detaching/moving its portrait or nameplate from their world geometry.
   screen.x -= 0.42 * focus;
   float tangent = lerp(0.753554051, 0.65, focus);
   float3 rd = normalize(forward + (right * screen.x + up * screen.y) * tangent);
   // Compute derivatives before the floor branch, where neighboring pixels
   // may hit different geometry. They follow actual screen/UI scaling.
   float3 rayDX = ddx(rd), rayDY = ddy(rd);
   float best = 1000.0;
   float3 colour = float3(0.018, 0.031, 0.036) * (1.0 - 0.35 * uv.y);
   if (rd.y < -0.0001) {
    float ground = -ro.y / rd.y;
    float3 groundPoint = ro + rd * ground;
    float3 groundDX = ground * rayDX + rd * (ro.y * rayDX.y / (rd.y * rd.y));
    float3 groundDY = ground * rayDY + rd * (ro.y * rayDY.y / (rd.y * rd.y));
    float2 slabs = groundPoint.xz / float2(1.55, 1.15);
    float2 footprint = clamp((abs(groundDX.xz) + abs(groundDY.xz)) / float2(1.55, 1.15), 0.0001, 64.0);
    float2 seamCoverage = saturate((GallerySeamIntegral(slabs + footprint * 0.5)
                                  - GallerySeamIntegral(slabs - footprint * 0.5)) / footprint);
    float seam = 1.0 - (1.0 - seamCoverage.x) * (1.0 - seamCoverage.y);
    float variation = frac(sin(dot(floor(slabs), float2(12.9898, 78.233))) * 43758.5453);
    float grain = sin(groundPoint.x * 7.0 + sin(groundPoint.z * 3.0)) * 0.005;
    colour = float3(0.15, 0.155, 0.15) * (0.92 + 0.10 * variation) + grain;
    colour = lerp(colour, float3(0.038, 0.043, 0.042), seam);
    float contact = 1.0;
    [unroll]
    for (int shadow = 0; shadow < 3; shadow++) {
     float a = (shadow - 1.0) * 0.65;
     float2 radial = float2(sin(a), cos(a));
     float2 horizontal = float2(cos(a), -sin(a));
     float2 delta = groundPoint.xz - radial * 3.25;
     float2 local = float2(dot(delta, horizontal) / 0.58, dot(delta, radial) / 0.42);
     contact *= 1.0 - 0.62 * exp(-dot(local, local) * 1.4);
     float2 cast = float2(dot(delta, horizontal) / 0.68, (dot(delta, radial) - 0.42) / 0.85);
     contact *= 1.0 - 0.20 * exp(-dot(cast, cast));
    }
    colour *= contact * GalleryLighting(groundPoint, float3(0,1,0), angle, focus);
    best = ground;
   }
   // Enclosing curved wall, divided into broad dark architectural panels.
   float cylinderA = dot(rd.xz, rd.xz);
   float cylinderB = dot(ro.xz, rd.xz);
   float cylinderC = dot(ro.xz, ro.xz) - 5.6 * 5.6;
   float discriminant = cylinderB * cylinderB - cylinderA * cylinderC;
   if (cylinderA > 0.00001 && discriminant > 0.0) {
    float wallT = (-cylinderB + sqrt(discriminant)) / cylinderA;
    float3 wallPoint = ro + rd * wallT;
    if (wallT > 0.001 && wallT < best && wallPoint.y >= 0.0 && wallPoint.y <= 4.8) {
     float theta = atan2(wallPoint.x, wallPoint.z);
     float panel = abs(frac(theta / 0.26 + 0.5) - 0.5) * 0.26 * 5.6;
     float joint = 1.0 - smoothstep(0.008, 0.022, panel);
     float panelVariation = 0.93 + 0.07 * cos(floor(theta / 0.26 + 0.5) * 2.1);
     colour = float3(0.095, 0.115, 0.12) * panelVariation;
     colour = lerp(colour, float3(0.020, 0.029, 0.031), joint);
     float trim = min(abs(wallPoint.y - 1.05), abs(wallPoint.y - 3.25));
     colour = lerp(colour, float3(0.23, 0.19, 0.115), 1.0 - smoothstep(0.010, 0.022, trim));
     float wallShadow = 1.0;
     [unroll]
     for (int shadow = 0; shadow < 3; shadow++) {
      float a = (shadow - 1.0) * 0.65;
      float2 offset = float2((theta - a) * 5.6, wallPoint.y - 1.55);
      float2 distanceToFrame = max(abs(offset) - float2(0.90, 1.20), 0.0);
      wallShadow *= 1.0 - 0.42 * exp(-dot(distanceToFrame, distanceToFrame) / 0.16);
     }
     colour *= wallShadow;
     float3 wallNormal = -normalize(float3(wallPoint.x, 0.0, wallPoint.z));
     colour *= GalleryLighting(wallPoint, wallNormal, angle, focus);
     colour *= lerp(0.58, 1.0, smoothstep(0.0, 0.45, wallPoint.y));
     best = wallT;
    }
   }
   // Two top-hung banners occupy the angular gaps behind the portraits.
   // Their material coordinates follow the cloth; depth competes with the
   // same nearest-hit distance as the floor, stands, and portrait frames.
   [unroll]
   for (int flag = 0; flag < 2; flag++) {
    float side = flag == 0 ? -1.0 : 1.0;
    float a = side * 0.325;
    float3 horizontal = float3(cos(a), 0.0, -sin(a));
    float3 normal = float3(sin(a), 0.0, cos(a));
    float3 centre = float3(sin(a) * 4.25, 2.50, cos(a) * 4.25);
    float3 relative = ro - centre;
    float3 p = float3(dot(relative, horizontal), relative.y, dot(relative, normal));
    float3 d = float3(dot(rd, horizontal), rd.y, dot(rd, normal));
    float handedness = -side;
    float face;
    float rod = GalleryBox(p - float3(0.0, 0.93, 0.0), d, float3(0.43, 0.022, 0.025), face);
    if (rod < best) { best = rod; colour = float3(0.52, 0.41, 0.22) * (0.8 + 0.2 * face); }
    float bounds = GalleryBox(p, d, float3(0.351, 0.901, 0.06), face);
    if (bounds < best && abs(d.z) > 0.0001) {
     float t = -p.z / d.z;
     [unroll]
     for (int iteration = 0; iteration < 4; iteration++) {
      float3 clothPoint = p + d * t;
      float3 wave = GalleryFlagWave(clothPoint.xy, handedness, flag * 1.7);
      float derivative = d.z - wave.y * d.x - wave.z * d.y;
      if (abs(derivative) > 0.0001) t -= (clothPoint.z - wave.x) / derivative;
     }
     float3 hit = p + d * t;
     float3 wave = GalleryFlagWave(hit.xy, handedness, flag * 1.7);
     if (t > 0.001 && t < best && abs(hit.x) < 0.35 && abs(hit.y) < 0.90
         && abs(hit.z - wave.x) < 0.001) {
      // Extend the tricolour vertically without stretching the central eagle.
      float2 flagUV = float2(hit.x / 0.70 + 0.5, saturate(0.5 - hit.y / 0.444));
      float4 cloth = float4(0,0,0,0);
#ifdef ANIMATED
#ifdef NUM_ANIMATIONS_2
      cloth = tex2Dlod0(MexicanFlag, flagUV);
      cloth.rgb *= saturate(ConstantData[8].y);
#endif
#endif
      if (cloth.a > 0.5) {
       float hem = min(0.35-abs(hit.x),0.90-abs(hit.y));
       cloth.rgb = lerp(float3(0.58,0.45,0.22),cloth.rgb,smoothstep(0.008,0.018,hem));
       float3 clothNormal = normalize(float3(-wave.y, -wave.z, 1.0));
       float light = 0.58 + 0.42 * abs(dot(clothNormal, normalize(float3(-0.35, 0.6, -0.72))));
       best = t;
       colour = cloth.rgb * light;
      }
     }
    }
   }
   [unroll]
   for (int i = 0; i < 3; i++) {
    float a = ((float)i - 1.0) * 0.65;
    float3 horizontal = float3(cos(a), 0.0, -sin(a));
    float3 normal = float3(sin(a), 0.0, cos(a));
    float3 centre = float3(sin(a) * 3.25, 1.55, cos(a) * 3.25);
    float3 relative = ro - centre;
    float3 p = float3(dot(relative, horizontal), relative.y, dot(relative, normal));
    float3 d = float3(dot(rd, horizontal), rd.y, dot(rd, normal));
    float face;
    float backing = GalleryBox(p - float3(0.0, 0.0, 0.09), d, float3(0.77, 1.10, 0.075), face);
    if (backing < best) {
     best = backing;
     colour = float3(0.25, 0.215, 0.15) * (0.62 + 0.38 * face)
              * GalleryLighting(ro + rd * backing, -normal, angle, focus);
    }
    float fixture = GalleryBox(p - float3(0.0, 1.90, -0.25), d, float3(0.23, 0.065, 0.14), face);
    if (fixture < best) { best = fixture; colour = float3(0.23, 0.20, 0.14) * (0.65 + 0.35 * face); }
    float lens = GalleryBox(p - float3(0.0, 1.83, -0.26), d, float3(0.18, 0.008, 0.09), face);
    if (lens < best) {
     best = lens;
     float selected = exp(-18.0 * (a - angle) * (a - angle));
     colour = float3(0.92, 0.75, 0.46) * (0.55 + 0.45 * selected);
    }
    // Three splayed walnut legs, a lower brace and a projecting picture ledge.
    [loop]
    for (int timber = 0; timber < 5; timber++) {
     float3 start, end;
     float2 width = float2(0.045,0.045);
     if (timber < 2) {
      float side = timber == 0 ? -1.0 : 1.0;
      start = float3(side*0.50,-1.50,0.10);
      end = float3(side*0.22,-0.65,0.20);
     } else if (timber == 2) {
      start = float3(0.0,-1.50,0.68);
      end = float3(0.0,-0.65,0.22);
     } else if (timber == 3) {
      start = float3(-0.43,-1.30,0.12);
      end = float3(0.43,-1.30,0.12);
      width = float2(0.035,0.035);
     } else {
      start = float3(-0.82,-1.115,-0.015);
      end = float3(0.82,-1.115,-0.015);
      width = float2(0.045,0.14);
     }
     float3 timberNormal, timberColour;
     float stand = GalleryWoodBeam(p,d,start,end,width,timberNormal,timberColour);
     if (stand < best) {
      best = stand;
      float3 worldNormal = horizontal*timberNormal.x + float3(0,1,0)*timberNormal.y + normal*timberNormal.z;
      colour = timberColour * GalleryLighting(ro + rd*stand,worldNormal,angle,focus);
     }
    }
    if (abs(d.z) > 0.00001) {
     float hitT = -p.z / d.z;
     float2 hit = (p + d * hitT).xy;
     if (hitT > 0.001 && hitT < best && abs(hit.x) < 0.74 && abs(hit.y) < 1.07) {
      best = hitT;
      float border = min(0.74 - abs(hit.x), 1.07 - abs(hit.y));
      float3 surface = ro + rd * hitT;
      float3 illumination = GalleryLighting(surface, -normal, angle, focus);
      colour = float3(0.075, 0.09, 0.095);
      if (border < 0.055) {
       float edgeX = step(0.74 - abs(hit.x), 1.07 - abs(hit.y));
       float3 bevel = normalize(float3(sign(hit.x) * edgeX * 0.6, sign(hit.y) * (1.0 - edgeX) * 0.6, -1.0));
       float3 lampDirection = normalize(float3(0.0, 2.0, -0.35) - float3(hit, 0.0));
       float3 halfVector = normalize(lampDirection - normalize(d));
       float specular = pow(saturate(dot(bevel, halfVector)), 24.0);
       colour = float3(0.40, 0.335, 0.22) * (0.65 + 0.35 * saturate(border / 0.055));
       colour += float3(0.65, 0.53, 0.32) * specular * 0.35;
       if (border < 0.006) colour *= 0.55;
      }
      if (border >= 0.055) {
       float3 hitDX = rayDX * hitT + rd * (p.z * dot(rayDX, normal) / (d.z * d.z));
       float3 hitDY = rayDY * hitT + rd * (p.z * dot(rayDY, normal) / (d.z * d.z));
       float2 matDX = float2(dot(hitDX, horizontal), hitDX.y);
       float2 matDY = float2(dot(hitDY, horizontal), hitDY.y);
       float ornamentAA = clamp(max(length(matDX), length(matDY)) * 0.55, 0.001, 0.035);
       colour = GalleryFrameOrnament(hit, ornamentAA, colour, i);
      }
      if (abs(hit.x) < 0.58 && hit.y > -0.65 && hit.y < 0.91) {
       float2 photoUV = float2(hit.x / 1.16 + 0.5, (0.91 - hit.y) / 1.56);
       float4 photo = float4(0.09, 0.11, 0.12, 1.0);
#ifdef ANIMATED
       if (i == 0) photo = tex2Dlod0(PortraitLeft, photoUV);
       else if (i == 1) photo = tex2Dlod0(PortraitCentre, photoUV);
#ifdef NUM_ANIMATIONS_2
       else photo = tex2Dlod0(PortraitRight, photoUV);
       if (i == 2) photo.rgb *= saturate(ConstantData[8].y);
#endif
       // Keep the native overlay buffer live in the compiled shader. Its
       // reflected binding is required for the engine to support animations
       // and supply slots 1..4. The scrolling overlays' blend factor is 1.
       if (i < 2) photo.rgb *= saturate(ConstantData[3].y);
#endif
       colour = lerp(float3(0.04, 0.05, 0.055), photo.rgb, photo.a);
      }
      if (abs(hit.x) < 0.66 && hit.y > -1.0 && hit.y < -0.75) {
       colour = float3(0.08, 0.10, 0.10);
      }
      colour *= illumination;
     }
     float badgeT = (-0.035 - p.z) / d.z;
     float2 badgeHit = (p + d * badgeT).xy;
     if (badgeT > 0.001 && badgeT < best && abs(badgeHit.x) < 0.84
         && badgeHit.y > 0.89 && badgeHit.y < 1.76) {
      float3 badgeDX = rayDX*badgeT-rd*((-0.035-p.z)*dot(rayDX,normal)/(d.z*d.z));
      float3 badgeDY = rayDY*badgeT-rd*((-0.035-p.z)*dot(rayDY,normal)/(d.z*d.z));
      float aa = clamp(max(length(badgeDX),length(badgeDY))*0.55,0.001,0.035);
      float4 swag = GalleryBadgeSwag(badgeHit,aa);
      float3 badgeLight = GalleryLighting(ro + rd*badgeT,-normal,angle,focus);
      colour = lerp(colour,swag.rgb*badgeLight,swag.a);
      float badgeAlpha = 0.0;
      if (abs(badgeHit.x) < 0.29 && badgeHit.y > 1.11 && badgeHit.y < 1.69) {
       float2 badgeUV = float2(badgeHit.x / 0.58 + 0.5, (1.69 - badgeHit.y) / 0.58);
       float2 cell = float2(i == 1 ? 1.0 : 0.0, i == 2 ? 1.0 : 0.0);
       float4 badge = tex2Dlod0(BaseTexture, (cell + badgeUV) * 0.5);
       colour = lerp(colour,badge.rgb*badgeLight,badge.a);
       badgeAlpha = badge.a;
      }
      if (max(swag.a,badgeAlpha) > 0.001) {
       best = badgeT;
      }
     }
    }
   }
   float haze = 1.0 - exp(-min(best, 12.0) * 0.022);
   colour = lerp(colour, float3(0.025, 0.033, 0.037), haze);
   float2 vignette = (uv - float2(0.5, 0.45)) * float2(1.1, 1.0);
   colour *= 1.0 - 0.32 * smoothstep(0.12, 0.65, dot(vignette, vignette));
   colour *= 1.0 - focus * 0.65 * (1.0 - smoothstep(0.35, 0.55, uv.x));
   if (uv.x < 0.0026 || uv.x > 0.9974 || uv.y < 0.0023 || uv.y > 0.9977) colour = float3(0.20, 0.47, 0.47);
   return float4(colour, 1.0);
  }
  float4 DrawGalleryAA(float2 uv, float payload) {
   // Four fixed quarter-pixel rays: real silhouette/nameplate coverage, not
   // an image blur. Screen derivatives keep the footprint correct at UI scales.
   float2 dx = ddx(uv) * 0.25;
   float2 dy = ddy(uv) * 0.25;
   return (DrawGallery(uv - dx - dy, payload)
         + DrawGallery(uv + dx - dy, payload)
         + DrawGallery(uv - dx + dy, payload)
         + DrawGallery(uv + dx + dy, payload)) * 0.25;
  }
 ]]
 MainCode PixelGalleryUp
 [[
  float4 main(VS_OUTPUT v) : PDX_COLOR { return DrawGalleryAA(v.uv, v.payload); }
 ]]
 MainCode PixelGalleryDisable
 [[
  float4 main(VS_OUTPUT v) : PDX_COLOR {
   float4 c = DrawGalleryAA(v.uv, v.payload);
   c.a *= Color.a;
   return c;
  }
 ]]
}
BlendState BlendState {
 BlendEnable = yes
 SourceBlend = "src_alpha"
 DestBlend = "inv_src_alpha"
}
Effect Up { VertexShader = "VertexGallery" PixelShader = "PixelGalleryUp" }
Effect Over { VertexShader = "VertexGallery" PixelShader = "PixelGalleryUp" }
Effect Down { VertexShader = "VertexGallery" PixelShader = "PixelGalleryUp" }
Effect Disable { VertexShader = "VertexGallery" PixelShader = "PixelGalleryDisable" }
