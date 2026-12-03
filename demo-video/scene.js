const $ = selector => document.querySelector(selector);
const app = $('#app');
const cursor = $('#cursor');
const pointer = {x: 686, y: 381};
const clock = {time: 0};
// Measure every target in app pixels, independently of the presentation scale.
function center(selector) {
  const rect = $(selector).getBoundingClientRect();
  const parent = app.getBoundingClientRect();
  return {x: (rect.left - parent.left + rect.width / 2) * app.offsetWidth / parent.width,
    y: (rect.top - parent.top + rect.height / 2) * app.offsetHeight / parent.height};
}
const timeline = gsap.timeline({paused: true});
const clicks = [[3, '#paint'], [5, '#wheel'], [5.5, '#view-mode'],
  [6, '[data-mode="wireframe"]'], [6.7, '#view-mode'], [7.2, '[data-mode="shaded"]'],
  [10.5, '#projection'], [11.5, '#environment'], [12.2, '#field'],
  [13.1, '#environment'], [13.7, '#studio']];
for (const [time, selector] of clicks) {
  timeline.to(pointer, {...center(selector), duration: .35, ease: 'power2.inOut'}, time - .35);
  timeline.to(cursor, {scale: .82, duration: .08, yoyo: true, repeat: 1}, time);
}
// Park the pointer while appearance changes and the vehicle keeps turning.
timeline.to(pointer, {x: 700, y: 570, duration: .45, ease: 'power2.inOut'}, 7.5);
timeline.to(pointer, {x: 700, y: 570, duration: .45, ease: 'power2.inOut'}, 14.1);
const svgNS = 'http://www.w3.org/2000/svg';
const axes = ['#e2564a', '#34c759', '#0a84ff'].flatMap((color, axis) => [1, -1].map(sign => {
  const line = document.createElementNS(svgNS, 'line');
  line.setAttribute('stroke-width', '1.25'); line.setAttribute('stroke-opacity', '.85');
  const dot = document.createElementNS(svgNS, 'circle');
  dot.setAttribute('fill-opacity', '.92');
  return {line, dot, color, axis, sign};
}));
function draw() {
  const t = clock.time, wire = t >= 6 && t < 7.2;
  gsap.set(cursor, {x: pointer.x, y: pointer.y});
  gsap.set($('#menu-panel'), {opacity: (t >= 5.5 && t < 6) || (t >= 6.7 && t < 7.2) ? 1 : 0});
  gsap.set($('#environment-panel'), {opacity: (t >= 11.5 && t < 12.2) || (t >= 13.1 && t < 13.7) ? 1 : 0});
  $('#sidebar').classList.toggle('material', t >= 3 && t < 5);
  $('#sidebar').classList.toggle('mesh', t >= 5);
  // Appearance is an editorial cut between real light/dark styles, not a fictional toolbar control.
  app.classList.toggle('dark', t >= 8 && t < 9.5);
  $('#view-mode-label').textContent = wire ? 'Wireframe' : 'Shaded';
  $('#view-mode > img').src = `./assets/icons/inspector/view-${wire ? 'wireframe' : 'shaded'}.svg`;
  $('#projection').classList.toggle('engaged', t >= 10.5);
  $('#projection > img').src = `./assets/icons/inspector/proj-${t >= 10.5 ? 'orthographic' : 'perspective'}.svg`;
  for (const mode of ['shaded', 'wireframe']) $(`[data-mode="${mode}"]`).classList.toggle('current', wire === (mode === 'wireframe'));
  for (const [id, active] of [['neutral', t < 12.2], ['field', t >= 12.2 && t < 13.7], ['studio', t >= 13.7]]) $('#' + id).classList.toggle('chosen', active);
  const yaw = (35 + 360 * t / 15) * Math.PI / 180, pitch = -18 * Math.PI / 180;
  const projected = [[Math.cos(yaw), Math.sin(yaw) * Math.sin(pitch)], [0, Math.cos(pitch)], [-Math.sin(yaw), Math.cos(yaw) * Math.sin(pitch)]];
  const depths = [Math.sin(yaw) * Math.cos(pitch), -Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch)];
  const frontDepth = Math.max(...depths.map(Math.abs));
  const sorted = [...axes].sort((a, b) => depths[a.axis] * a.sign - depths[b.axis] * b.sign);
  sorted.forEach(({line, dot, color, axis, sign}) => {
    const x = 38 + projected[axis][0] * sign * 24, y = 38 - projected[axis][1] * sign * 24;
    const ink = sign > 0 ? color : (t >= 8 && t < 9.5 ? '#a0a0a5' : '#858588');
    const radius = (sign > 0 ? 7 : 5) * (depths[axis] * sign < frontDepth - .001 ? .85 : 1);
    for (const [key, value] of Object.entries({x1:38, y1:38, x2:x, y2:y, stroke:ink})) line.setAttribute(key, value);
    dot.setAttribute('cx', x); dot.setAttribute('cy', y); dot.setAttribute('r', radius); dot.setAttribute('fill', ink);
  });
  // Match the native gizmo: all axis strokes first, then depth-sorted balls.
  sorted.forEach(({line}) => $('#gizmo-axes').append(line));
  sorted.forEach(({dot}) => $('#gizmo-axes').append(dot));
}
timeline.to(clock, {time: 15, duration: 15, ease: 'none'}, 0);
timeline.eventCallback('onUpdate', draw);
window.__timelines = {demo: timeline};
draw();
