// 등사(リソ) 인쇄 느낌: 잉크 번짐·얼룩 필터를 문서에 심음. 쓰는 법: class="ink"(파랑) / "ink red"(빨강), 필터는 CSS 에서 url(#riso)
(function () {
  const svg = `<svg width="0" height="0" style="position:absolute">
  <filter id="riso" x="-5%" y="-5%" width="110%" height="110%">
    <feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="3" result="n"/>
    <feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -1.6 1.55" result="speck"/>
    <feComposite in="SourceGraphic" in2="speck" operator="in" result="inked"/>
    <feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="8" result="w"/>
    <feDisplacementMap in="inked" in2="w" scale="1.6" xChannelSelector="R" yChannelSelector="G"/>
  </filter>
  <filter id="risoBig" x="-5%" y="-5%" width="110%" height="110%">
    <feTurbulence type="fractalNoise" baseFrequency="0.55" numOctaves="2" seed="4" result="n"/>
    <feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -2.6 2.0" result="speck"/>
    <feComposite in="SourceGraphic" in2="speck" operator="in" result="inked"/>
    <feTurbulence type="fractalNoise" baseFrequency="0.02" numOctaves="2" seed="9" result="w"/>
    <feDisplacementMap in="inked" in2="w" scale="5" xChannelSelector="R" yChannelSelector="G" result="rough"/>
    <feTurbulence type="fractalNoise" baseFrequency="0.006" numOctaves="1" seed="2" result="blot"/>
    <feColorMatrix in="blot" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 0.8 0.45" result="blotA"/>
    <feComposite in="rough" in2="blotA" operator="in"/>
  </filter>
  <filter id="stamp" x="-10%" y="-10%" width="120%" height="120%">
    <feTurbulence type="fractalNoise" baseFrequency="0.7" numOctaves="3" seed="11" result="n"/>
    <feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -3.2 2.3" result="speck"/>
    <feComposite in="SourceGraphic" in2="speck" operator="in" result="s"/>
    <feTurbulence type="fractalNoise" baseFrequency="0.05" numOctaves="2" seed="12" result="w"/>
    <feDisplacementMap in="s" in2="w" scale="3" xChannelSelector="R" yChannelSelector="G"/>
  </filter>
  </svg>`;
  document.body.insertAdjacentHTML('afterbegin', svg);
})();
