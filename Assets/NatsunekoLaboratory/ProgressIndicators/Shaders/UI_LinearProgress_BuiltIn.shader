Shader "UI/LinearProgress_BuiltIn"
{
    Properties
    {
        [PerRendererData]_MainTex("Sprite Texture", 2D) = "white" {}
        _Color("Tint", Color) = (1,1,1,1)
        _TrackColor("Track Color", Color) = (0.88,0.88,0.88,1)

        _Udon_Bar1Left("Bar1 Left (0-1)", Range(0,1)) = 0
        _Udon_Bar1Right("Bar1 Right (0-1)", Range(0,1)) = 0.4
        _Udon_Bar2Left("Bar2 Left (0-1)", Range(0,1)) = 0
        _Udon_Bar2Right("Bar2 Right (0-1)", Range(0,1)) = 0

        _CornerRadius("Corner Radius (px-like)", Range(0,0.5)) = 0.5
        _EdgeSoftness("Edge Softness", Range(0.0001,0.05)) = 0.005

        [HideInInspector]_StencilComp("Stencil Comparison", Float) = 8
        [HideInInspector]_Stencil("Stencil ID", Float) = 0
        [HideInInspector]_StencilOp("Stencil Operation", Float) = 0
        [HideInInspector]_StencilWriteMask("Stencil Write Mask", Float) = 255
        [HideInInspector]_StencilReadMask("Stencil Read Mask", Float) = 255
        [HideInInspector]_ColorMask("Color Mask", Float) = 15
        [HideInInspector]_UseUIAlphaClip("Use Alpha Clip", Float) = 0
    }

    SubShader
    {
        Tags { "Queue"="Transparent" "IgnoreProjector"="True" "RenderType"="Transparent" "CanUseSpriteAtlas"="True" }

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
            #pragma target 2.0
            #pragma multi_compile __ UNITY_UI_CLIP_RECT
            #pragma multi_compile __ UNITY_UI_ALPHACLIP

            #include "UnityCG.cginc"
            #include "UnityUI.cginc"

            struct appdata_t { float4 vertex:POSITION; float4 color:COLOR; float2 texcoord:TEXCOORD0; };
            struct v2f { float4 vertex:SV_POSITION; fixed4 color:COLOR; float2 uv:TEXCOORD0; float4 worldPos:TEXCOORD1; };

            fixed4 _Color;
            fixed4 _TrackColor;
            float _Udon_Bar1Left, _Udon_Bar1Right;
            float _Udon_Bar2Left, _Udon_Bar2Right;
            float _CornerRadius;
            float _EdgeSoftness;

            v2f vert(appdata_t v)
            {
                v2f o;
                o.worldPos = v.vertex;
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv = v.texcoord;
                o.color = v.color;
                return o;
            }

            float RoundedBox(float2 p, float2 halfSize, float radius)
            {
                float2 d = abs(p) - halfSize + radius;
                return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - radius;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                #ifdef UNITY_UI_CLIP_RECT
                if (UnityGet2DClipping(i.worldPos.xy, _ClipRect) < 0.5) discard;
                #endif

                float2 uv = i.uv;
                float x = uv.x;

                float soft = _EdgeSoftness;

                // Bar masks (horizontal extent)
                float bar1 = smoothstep(_Udon_Bar1Left - soft, _Udon_Bar1Left + soft, x)
                           * (1.0 - smoothstep(_Udon_Bar1Right - soft, _Udon_Bar1Right + soft, x));

                float bar2 = smoothstep(_Udon_Bar2Left - soft, _Udon_Bar2Left + soft, x)
                           * (1.0 - smoothstep(_Udon_Bar2Right - soft, _Udon_Bar2Right + soft, x));

                float barMask = saturate(bar1 + bar2);

                // Track shape (rounded rectangle)
                float2 center = uv - 0.5;
                float aspect = 1.0; // UV is already normalized
                float2 halfSize = float2(0.5, 0.5);
                float radius = min(_CornerRadius, 0.5);
                float trackSdf = RoundedBox(center, halfSize, radius);
                float trackMask = 1.0 - smoothstep(-soft, soft, trackSdf);

                // Composite: bar color over track color
                fixed4 barColor = _Color * i.color;
                fixed4 trackColor = _TrackColor * i.color;

                fixed4 col = lerp(trackColor, barColor, barMask);
                col.a *= trackMask;

                #ifdef UNITY_UI_ALPHACLIP
                clip(col.a - 0.001);
                #endif

                return col;
            }
            ENDCG
        }
    }
}
