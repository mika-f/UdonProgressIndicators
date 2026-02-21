using UdonSharp;

using UnityEngine;
using UnityEngine.UI;

using VRC.SDKBase;

namespace NatsunekoLaboratory.ProgressIndicators
{
    [UdonBehaviourSyncMode(BehaviourSyncMode.NoVariableSync)]
    public class UICircularProgressIndeterminate : UdonSharpBehaviour
    {
        [Header("Rotation")]
        [Tooltip("Base rotation speed in degrees per second")]
        public float rotationSpeedDegPerSec = 360f;

        [Header("Arc")]
        [Tooltip("Minimum arc length in degrees (at the start/end of each cycle)")]
        public float minArcDeg = 10f;

        [Tooltip("Maximum arc length in degrees (at the midpoint of each cycle)")]
        public float maxArcDeg = 270f;

        [Tooltip("Duration of one grow-shrink cycle in seconds (MUI default: 1.4)")]
        public float cycleSeconds = 1.4f;

        [SerializeField]
        private RawImage _img;

        private int _TailId;
        private int _HeadId;

        private void Start()
        {
            _TailId = VRCShader.PropertyToID("_Udon_TailAngle");
            _HeadId = VRCShader.PropertyToID("_Udon_HeadAngle");
        }

        private float Smoothstep01(float x)
        {
            x = Mathf.Clamp01(x);
            return x * x * (3f - 2f * x);
        }

        private void Update()
        {
            if (!_img.material) return;

            var t = Time.time;
            var cycle = Mathf.Max(0.001f, cycleSeconds);

            // Base rotation: both head and tail advance at this rate
            var baseAngle = t * rotationSpeedDegPerSec;

            // Cycle progress
            var totalCycles = t / cycle;
            var cycleIndex = Mathf.FloorToInt(totalCycles);
            var u = totalCycles - cycleIndex;

            var extraArc = maxArcDeg - minArcDeg;

            // Growth phase (first half):  head runs ahead, tail stays
            // Shrink phase (second half): tail catches up, head stays
            // Both offsets are monotonically non-decreasing within a cycle
            float headLead;
            float tailLag;

            if (u < 0.5f)
            {
                headLead = Smoothstep01(u * 2f) * extraArc;
                tailLag = 0f;
            }
            else
            {
                headLead = extraArc;
                tailLag = Smoothstep01((u - 0.5f) * 2f) * extraArc;
            }

            // Accumulate extra offset from all previous cycles for continuity
            var accumulated = cycleIndex * extraArc;

            var tail = baseAngle + accumulated + tailLag;
            var head = tail + minArcDeg + (headLead - tailLag);

            _img.material.SetFloat(_TailId, tail);
            _img.material.SetFloat(_HeadId, head);
        }
    }
}
