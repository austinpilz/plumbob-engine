#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

// Works out every lamp's shadows on the spot, for when no lamp maps are kept.
#include "lampLiveInputs.glsl"
#define AMBIENT_PASS
#define LAMP_LIGHT_PASS
#include "lampLight.glsl"
