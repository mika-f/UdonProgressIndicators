using UdonSharp;

using UnityEngine;
using UnityEngine.UI;

using VRC.SDKBase;

namespace NatsunekoLaboratory.ProgressIndicators
{
    /// <summary>
    /// MUI-style linear indeterminate progress animation.
    /// Two bars slide across the track at different speeds, mimicking the CSS keyframes
    /// "MuiLinearProgress-keyframes-indeterminate1" and "indeterminate2".
    /// </summary>
    [UdonBehaviourSyncMode(BehaviourSyncMode.NoVariableSync)]
    public class UILinearProgressIndeterminate : UdonSharpBehaviour
    {
        [Header("Animation")]
        [Tooltip("Duration of one full cycle in seconds (MUI default: 2.1)")]
        public float cycleSeconds = 2.1f;

        [SerializeField]
        private RawImage _img;

        private int _Bar1LeftId;
        private int _Bar1RightId;
        private int _Bar2LeftId;
        private int _Bar2RightId;

        private void Start()
        {
            _Bar1LeftId = VRCShader.PropertyToID("_Udon_Bar1Left");
            _Bar1RightId = VRCShader.PropertyToID("_Udon_Bar1Right");
            _Bar2LeftId = VRCShader.PropertyToID("_Udon_Bar2Left");
            _Bar2RightId = VRCShader.PropertyToID("_Udon_Bar2Right");
        }

        // Evaluate cubic Bezier curve B(t) for one axis
        // Control points: P0=0, P1=p1, P2=p2, P3=1
        private float BezierAxis(float t, float p1, float p2)
        {
            var mt = 1f - t;
            return 3f * mt * mt * t * p1 + 3f * mt * t * t * p2 + t * t * t;
        }

        // Derivative of cubic Bezier B'(t) for one axis
        private float BezierAxisDeriv(float t, float p1, float p2)
        {
            var mt = 1f - t;
            return 3f * mt * mt * p1 + 6f * mt * t * (p2 - p1) + 3f * t * t * (1f - p2);
        }

        // CSS cubic-bezier(x1,y1,x2,y2): given progress x in [0,1], return eased value
        private float CubicBezier(float x, float x1, float y1, float x2, float y2)
        {
            if (x <= 0f) return 0f;
            if (x >= 1f) return 1f;

            // Newton-Raphson: find parameter t such that BezierAxis(t, x1, x2) == x
            var t = x;
            for (var i = 0; i < 8; i++)
            {
                var err = BezierAxis(t, x1, x2) - x;
                var d = BezierAxisDeriv(t, x1, x2);
                if (Mathf.Abs(d) < 1e-6f) break;
                t -= err / d;
                t = Mathf.Clamp01(t);
            }

            return BezierAxis(t, y1, y2);
        }

        private void Update()
        {
            if (!_img.material) return;

            var t = Time.time;
            var cycle = Mathf.Max(0.001f, cycleSeconds);

            // Bar 1: cubic-bezier(0.65, 0.815, 0.735, 0.395), no delay
            // CSS keyframes: 0% { left:-35%; right:100% } 60% { left:100%; right:-90% } 100% { same }
            var u1 = Mathf.Repeat(t / cycle, 1.0f);
            float bar1Left, bar1Right;

            if (u1 < 0.6f)
            {
                var p = u1 / 0.6f;
                var e = CubicBezier(p, 0.65f, 0.815f, 0.735f, 0.395f);
                bar1Left = Mathf.Lerp(-0.35f, 1.0f, e);
                bar1Right = Mathf.Lerp(0.0f, 1.9f, e);  // 1 - right%: 1-1.0=0, 1-(-0.9)=1.9
            }
            else
            {
                bar1Left = 1.0f;
                bar1Right = 1.9f;
            }

            // Bar 2: cubic-bezier(0.165, 0.84, 0.44, 1), delay 1.15s
            // CSS keyframes: 0% { left:-200%; right:100% } 60% { left:107%; right:-8% } 100% { same }
            var delay2 = 1.15f / cycle;
            var u2 = Mathf.Repeat(t / cycle - delay2, 1.0f);
            float bar2Left, bar2Right;

            if (u2 < 0.6f)
            {
                var p = u2 / 0.6f;
                var e = CubicBezier(p, 0.165f, 0.84f, 0.44f, 1.0f);
                bar2Left = Mathf.Lerp(-2.0f, 1.07f, e);
                bar2Right = Mathf.Lerp(0.0f, 1.08f, e);  // 1-1.0=0, 1-(-0.08)=1.08
            }
            else
            {
                bar2Left = 1.07f;
                bar2Right = 1.08f;
            }

            // Clamp to visible range for shader
            _img.material.SetFloat(_Bar1LeftId, Mathf.Clamp(bar1Left, 0f, 1f));
            _img.material.SetFloat(_Bar1RightId, Mathf.Clamp(bar1Right, 0f, 1f));
            _img.material.SetFloat(_Bar2LeftId, Mathf.Clamp(bar2Left, 0f, 1f));
            _img.material.SetFloat(_Bar2RightId, Mathf.Clamp(bar2Right, 0f, 1f));
        }
    }
}
