#version 450
#extension GL_GOOGLE_include_directive : require
#include "lot.glsl"

#define LAMP_ATLAS_PASS
#include "lampLiveInputs.glsl"
#define AMBIENT_PASS
#define LAMP_LIGHT_PASS
#include "lampLight.glsl"
