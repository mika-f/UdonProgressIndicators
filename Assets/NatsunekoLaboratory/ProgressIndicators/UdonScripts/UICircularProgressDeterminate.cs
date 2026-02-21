using UdonSharp;

using UnityEngine;
using UnityEngine.UI;

using VRC.SDKBase;

namespace NatsunekoLaboratory.ProgressIndicators
{
    [UdonBehaviourSyncMode(BehaviourSyncMode.NoVariableSync)]
    public class UICircularProgressDeterminate : UdonSharpBehaviour
    {
        [Header("Progress")]
        [Tooltip("Progress value (0.0 = empty, 1.0 = full circle)")]
        [Range(0f, 1f)]
        public float progress = 0f;

        [Header("Appearance")]
        [Tooltip("Start angle offset in degrees (0 = 12 o'clock, clockwise)")]
        public float startAngleDeg = 0f;

        [SerializeField]
        private RawImage _img;

        private int _TailId;
        private int _HeadId;

        private void Start()
        {
            _TailId = VRCShader.PropertyToID("_Udon_TailAngle");
            _HeadId = VRCShader.PropertyToID("_Udon_HeadAngle");
        }

        private void Update()
        {
            if (!_img.material) return;

            var arcDeg = Mathf.Clamp01(progress) * 360f;
            var tail = startAngleDeg;
            var head = startAngleDeg + arcDeg;

            _img.material.SetFloat(_TailId, tail);
            _img.material.SetFloat(_HeadId, head);
        }
    }
}
