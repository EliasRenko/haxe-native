package shaders;

import data.Shader;

@:shaderSourceVert("
    #version 330 core

    layout (location = 0) in vec3 aPos;
    layout (location = 1) in vec2 aTexCoord;

    uniform mat4 uMatrix;
    out vec2 TexCoord;

    void main() {
        gl_Position = uMatrix * vec4(aPos, 1.0);
        TexCoord = aTexCoord;
    }
")

@:shaderSourceFrag("
    #version 330 core

    in vec2 TexCoord;
    out vec4 FragColor;

    uniform sampler2D uTexture;
    uniform vec4 uTint = vec4(1.0);
    uniform float uAlpha = 1.0;

    void main() {
        vec4 texColor = texture(uTexture, TexCoord);
        FragColor = vec4(texColor.rgb * uTint.rgb, texColor.a * uTint.a * uAlpha);
    }
")

@:uniform("uMatrix", Matrix)
@:uniform("uTexture", Texture)
@:uniform("uTint", Vec4)
@:uniform("uAlpha", Float)
class SpriteShader extends Shader {}
