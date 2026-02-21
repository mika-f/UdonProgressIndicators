Shader "UI/CircularProgress_BuiltIn"
{
    Properties
    {
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Color) = (1, 1, 1, 1)

        _Thickness ("Thickness", Range(0.01, 0.5)) = 0.08
        _Radius ("Radius", Range(0.01, 0.5)) = 0.44

        _Udon_TailAngle ("Tail Angle (deg)", Float) = 0
        _Udon_HeadAngle ("Head Angle (deg)", Float) = 90

        _Antialias ("Antialias Width", Range(0.5, 4.0)) = 1.5

        // Unity UI stencil support
        [HideInInspector] _StencilComp ("Stencil Comparison", Float) = 8
        [HideInInspector] _Stencil ("Stencil ID", Float) = 0
        [HideInInspector] _StencilOp ("Stencil Operation", Float) = 0
        [HideInInspector] _StencilWriteMask ("Stencil Write Mask", Float) = 255
        [HideInInspector] _StencilReadMask ("Stencil Read Mask", Float) = 255
        [HideInInspector] _ColorMask ("Color Mask", Float) = 15
        [HideInInspector] _UseUIAlphaClip ("Use Alpha Clip", Float) = 0
    }

    SubShader
    {
        Tags
        {
            "Queue" = "Transparent"
            "IgnoreProjector" = "True"
            "RenderType" = "Transparent"
            "CanUseSpriteAtlas" = "True"
        }

        Stencil
        {
            Ref [_Stencil]
            Comp [_StencilComp]
            Pass [_StencilOp]
            ReadMask [_StencilReadMask]
            WriteMask [_StencilWriteMask]
        }

        Cull Off
        Lighting Off
        ZWrite Off
        ZTest [unity_GUIZTestMode]
        Blend SrcAlpha OneMinusSrcAlpha
        ColorMask [_ColorMask]

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_local _ UNITY_UI_CLIP_RECT
            #pragma multi_compile_local _ UNITY_UI_ALPHACLIP

            #include "UnityCG.cginc"
            #include "UnityUI.cginc"

            struct appdata
            {
                float4 vertex   : POSITION;
                float4 color    : COLOR;
                float2 texcoord : TEXCOORD0;
            };

            struct v2f
            {
                float4 pos      : SV_POSITION;
                fixed4 color    : COLOR;
                float2 uv       : TEXCOORD0;
                float4 worldPos : TEXCOORD1;
            };

            sampler2D _MainTex;
            fixed4 _Color;
            float4 _ClipRect;
            float _Thickness;
            float _Radius;
            float _Udon_TailAngle;
            float _Udon_HeadAngle;
            float _Antialias;

            static const float PI  = 3.14159265359;
            static const float TAU = 6.28318530718;

            v2f vert(appdata v)
            {
                v2f o;
                o.pos      = UnityObjectToClipPos(v.vertex);
                o.worldPos = v.vertex;
                o.uv       = v.texcoord;
                o.color    = v.color * _Color;
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                // UI clipping
                #ifdef UNITY_UI_CLIP_RECT
                float2 inside = step(_ClipRect.xy, i.worldPos.xy)
                              * step(i.worldPos.xy, _ClipRect.zw);
                if (inside.x * inside.y < 0.5) discard;
                #endif

                // Centered UV: origin at center, range [-0.5, 0.5]
                float2 p = i.uv - 0.5;
                float dist = length(p);

                // --- Ring mask (SDF) ---
                float ringDist = abs(dist - _Radius);
                float halfThick = _Thickness * 0.5;
                float aaRing = fwidth(dist) * _Antialias;
                float ringAlpha = 1.0 - smoothstep(halfThick - aaRing, halfThick + aaRing, ringDist);

                // --- Arc mask (vector cross-product, no atan2) ---
                float tailRad = radians(_Udon_TailAngle);
                float headRad = radians(_Udon_HeadAngle);
                float arcLen  = headRad - tailRad;

                float arcAlpha;

                if (arcLen >= TAU)
                {
                    arcAlpha = 1.0;
                }
                else if (arcLen <= 0.0)
                {
                    arcAlpha = 0.0;
                }
                else
                {
                    // Direction vectors for tail and head edges
                    // Convention: angle 0 = top (12 o'clock), clockwise
                    // Direction = (sin(angle), cos(angle))
                    float2 tailDir = float2(sin(tailRad), cos(tailRad));
                    float2 headDir = float2(sin(headRad), cos(headRad));

                    // Cross products: continuous, no atan2 discontinuity
                    // cross(edgeDir, p) = edgeDir.x * p.y - edgeDir.y * p.x
                    //   negative => p is clockwise past this edge
                    //   positive => p is counter-clockwise before this edge
                    float crossTail = tailDir.x * p.y - tailDir.y * p.x;
                    float crossHead = headDir.x * p.y - headDir.y * p.x;

                    // Anti-alias widths from screen-space derivatives
                    float aaTail = fwidth(crossTail) * _Antialias;
                    float aaHead = fwidth(crossHead) * _Antialias;

                    // pastTail:   1 when pixel is clockwise past the tail edge
                    // beforeHead: 1 when pixel is counter-clockwise before the head edge
                    float pastTail   = smoothstep( aaTail, -aaTail, crossTail);
                    float beforeHead = smoothstep(-aaHead,  aaHead, crossHead);

                    if (arcLen < PI)
                    {
                        // Arc < 180: pixel must be past tail AND before head
                        arcAlpha = pastTail * beforeHead;
                    }
                    else
                    {
                        // Arc >= 180: pixel must be past tail OR before head
                        arcAlpha = 1.0 - (1.0 - pastTail) * (1.0 - beforeHead);
                    }
                }

                // Combine
                fixed4 col = i.color;
                col.a *= ringAlpha * arcAlpha;

                #ifdef UNITY_UI_ALPHACLIP
                clip(col.a - 0.001);
                #endif

                return col;
            }
            ENDCG
        }
    }
}
