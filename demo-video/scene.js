const $ = (selector) => document.querySelector(selector);
const app = $('#app');
const cursor = $('#cursor');
const pointer = { x: 686, y: 381 };
const clock = { time: 0 };
// offset coordinates stay in app pixels, independent of its presentation scale.
function center(selector) {
  const element = $(selector);
  const rect = element.getBoundingClientRect();
  const parent = app.getBoundingClientRect();
  return { x: (rect.left - parent.left + rect.width / 2) * app.offsetWidth / parent.width,
    y: (rect.top - parent.top + rect.height / 2) * app.offsetHeight / parent.height };
}
const timeline = gsap.timeline({ paused: true });
const clicks = [
  [3, '#paint'], [5, '#wheel'], [5.5, '#wire-chip'],
  [6, '[data-mode="wireframe"]'], [6.7, '#wire-chip'],
  [7.2, '[data-mode="shaded"]'], [8, '#appearance'],
  [9.5, '#appearance'], [10.5, '#projection'],
  [11.5, '#environment'], [12.2, '#field'],
  [13.1, '#environment'], [13.7, '#studio'],
];
// The wire chip is timed, so use its stable toolbar position even while hidden.
for (const [time, selector] of clicks) {
  const point = selector === '#wire-chip' ? { x:590, y:24 } : center(selector);
  timeline.to(pointer, { ...point, duration:0.35, ease:'power2.inOut' }, time - 0.35);
  timeline.to(cursor, { scale:0.82, duration:0.08, yoyo:true, repeat:1 }, time);
}
// Two deliberate orbit drags, with still holds while inspecting controls.
for (const [start, x, y, dx, dy] of [[0.6,650,380,70,-12],[14,650,380,-42,8]]) {
  timeline.to(pointer,{x,y,duration:0.25,ease:'power2.inOut'},start-0.25);
  timeline.to(pointer,{x:x+dx,y:y+dy,duration:0.7,ease:'sine.inOut'},start);
  timeline.to(cursor,{scale:0.85,duration:0.08},start);
  timeline.to(cursor,{scale:1,duration:0.08},start+0.7);
}
function draw() {
  const t = clock.time;
  const wire = t >= 6 && t < 7.2;
  gsap.set(cursor,{x:pointer.x,y:pointer.y});
  gsap.set($('#menu-panel'),{opacity:(t>=5.5&&t<6)||(t>=6.7&&t<7.2)?1:0});
  gsap.set($('#environment-panel'),{opacity:(t>=11.5&&t<12.2)||(t>=13.1&&t<13.7)?1:0});
  $('#sidebar').classList.toggle('material',t>=3&&t<5);
  $('#sidebar').classList.toggle('mesh',t>=5);
  app.classList.toggle('dark',t>=8&&t<9.5);
  $('#appearance').textContent=t>=8&&t<9.5?'Dark':'Light';
  $('#projection').textContent=t>=10.5?'Orthographic':'Perspective';
  for(const mode of ['shaded','wireframe']) $(`[data-mode="${mode}"]`).classList.toggle('current',wire === (mode==='wireframe'));
  for(const [id,active] of [['neutral',t<12.2],['field',t>=12.2&&t<13.7],['studio',t>=13.7]]) $('#'+id).classList.toggle('chosen',active);
}
timeline.to(clock,{time:15,duration:15,ease:'none'},0);
timeline.eventCallback('onUpdate', draw);
window.__timelines={demo:timeline};
draw();
