using UdonSharp;

using UnityEngine;
using UnityEngine.UI;

using VRC.SDKBase;

namespace NatsunekoLaboratory.ProgressIndicators
{
    [UdonBehaviourSyncMode(BehaviourSyncMode.NoVariableSync)]
    public class UILinearProgressDeterminate : UdonSharpBehaviour
    {
        [Header("Progress")]
        [Tooltip("Progress value (0.0 = empty, 1.0 = full bar)")]
        [Range(0f, 1f)]
        public float progress;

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

        private void Update()
        {
            if (!_img.material) return;

            var p = Mathf.Clamp01(progress);

            _img.material.SetFloat(_Bar1LeftId, 0f);
            _img.material.SetFloat(_Bar1RightId, p);
            _img.material.SetFloat(_Bar2LeftId, 0f);
            _img.material.SetFloat(_Bar2RightId, 0f);
        }
    }
}