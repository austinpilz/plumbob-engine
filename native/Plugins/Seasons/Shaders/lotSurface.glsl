const float DEPTH_UNIT = 27.712813;  // 32 cos 30°: scene pixels along the view axis per unit of x + y

int indoorBandH(ivec2 size) {
    if (size.x <= 1) return 1;
    int orient = int(ambient.clouds.z + 0.5);
    int hTiles = (orient & 1) == 0 ? int(ambient.drift.w + 0.5) : int(ambient.drift.z + 0.5);
    int margin = int(ambient.frame.w + 0.5);
    return hTiles > 0 ? hTiles + 2 * margin : size.x;
}

int indoorStories(ivec2 size, int bandH) {
    return size.x <= 1 ? 2 : max(1, size.y / (2 * bandH));
}

int indoorStories() {
    ivec2 size = textureSize(indoorMap, 0);
    return indoorStories(size, indoorBandH(size));
}

// PackIndoorCells stores rooms, elevations, floor parts and column flags, then walls, fences and window masks.
const int HAS_DIAGONAL_ROOM = 1;
const int HAS_ROOM = 2;
const int HAS_WINDOW_EDGE = 4;

int structureDistance(ivec4 ground) {
    return ground.a >> 4;
}

ivec4 indoorData(ivec2 at, int row, int width, int bandH) {
    if (width <= 1 || at.x < 0 || at.y < 0 || at.x >= width || at.y >= bandH) return ivec4(0);
    return ivec4(texelFetch(indoorMap, ivec2(at.x, at.y + row * bandH), 0) * 255.0 + 0.5);
}

ivec4 indoorCell(ivec2 at, int row) {
    ivec2 size = textureSize(indoorMap, 0);
    int bandH = indoorBandH(size);
    if (row < 0 || row >= indoorStories(size, bandH)) return ivec4(0);
    return indoorData(at, row, size.x, bandH);
}

int windowEdges(ivec2 at, int row) {
    ivec2 size = textureSize(indoorMap, 0);
    int bandH = indoorBandH(size);
    int stories = indoorStories(size, bandH);
    if (row < 0 || row >= stories) return 0;
    return indoorData(at, stories + row, size.x, bandH).g;
}

float floorHeight(int code, int row, float fallback) {
    return code == 0 ? fallback : ambient.contact.w + float(row) * STORY_HEIGHT + float(code - 1) / 8.0;
}

float indoors(vec3 lot) {
    ivec2 mSize = textureSize(indoorMap, 0);
    int bandH = indoorBandH(mSize);
    int stories = indoorStories(mSize, bandH);
    vec2 cell = lot.xy + ambient.frame.w - 0.5;
    ivec2 base = ivec2(floor(cell));
    vec2 f = clamp((fract(cell) - 0.5) / 0.2 + 0.5, 0.0, 1.0);
    float sum = 0.0;
    for (int i = 0; i < 4; i++) {
        float weight = ((i & 1) == 1 ? f.x : 1.0 - f.x) * ((i >> 1) == 1 ? f.y : 1.0 - f.y);
        if (weight == 0.0) continue;
        ivec2 at = base + ivec2(i & 1, i >> 1);
        ivec4 data = indoorData(at, 0, mSize.x, bandH);
        if (i == 0 && structureDistance(data) >= 2) return 0.0;
        int baseCode = data.g;
        if (baseCode == 0 || (data.a & HAS_ROOM) == 0) continue;
        float ground = ambient.contact.w + float(baseCode - 1) / 8.0;
        if (lot.z > ground + float(stories) * STORY_HEIGHT - 0.1) continue;
        int row = clamp(int(floor((lot.z - ground + 0.0999) / STORY_HEIGHT)), 0, stories - 1);
        if (row > 0) data = indoorData(at, row, mSize.x, bandH);
        if (data.r < 2) continue;
        int part = data.b & 7;
        if (part == 0) { sum += weight; continue; }
        vec2 toward = part == 1 ? vec2(1.0, -1.0) : part == 2 ? vec2(-1.0, 1.0) : part == 3 ? vec2(-1.0) : vec2(1.0);
        sum += weight * smoothstep(-0.06, 0.06, dot(lot.xy + ambient.frame.w - vec2(at) - 0.5, toward));
    }
    return sum;
}

float valueNoise(vec2 q) {
    vec2 i = floor(q), f = fract(q);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}

vec2 lotSource(vec2 camera) {
    vec2 size = ambient.drift.zw;
    int orientation = int(ambient.clouds.z + 0.5);
    return orientation == 1 ? vec2(camera.y, size.y - camera.x)
         : orientation == 2 ? size - camera
         : orientation == 3 ? vec2(size.x - camera.y, camera.x) : camera;
}
