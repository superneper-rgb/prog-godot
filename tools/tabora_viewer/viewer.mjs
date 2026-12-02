import * as THREE from 'three';
import { OrbitControls } from './vendor/examples/jsm/controls/OrbitControls.js';
import { GLTFLoader } from './vendor/examples/jsm/loaders/GLTFLoader.js';
import { addSwampWorld } from './swamp-world.mjs';

const viewport = document.getElementById('viewport');
const canvas = document.getElementById('map');
const status = document.getElementById('status');
const message = document.getElementById('load-message');
const reload = document.getElementById('reload');
const overview = document.getElementById('overview');
const shoreView = document.getElementById('shore');
const topView = document.getElementById('top');
const fly = document.getElementById('fly');
const aim = document.getElementById('aim');
const cameraHelp = document.getElementById('camera-help');
const speedOutput = document.getElementById('fly-speed');
const layers = [...document.querySelectorAll('.layers input')];
const storageKey = 'tabora-view';
const orbitHelp = cameraHelp.textContent;
const flightKeys = new Set([
  'KeyW', 'KeyA', 'KeyS', 'KeyD', 'KeyQ', 'KeyE', 'Space', 'ShiftLeft', 'ShiftRight',
  'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight',
]);

function report(text, error = false) {
  status.textContent = text;
  status.toggleAttribute('data-error', error);
}

function frameSamples(root) {
  const samples = [];
  const box = new THREE.Box3();
  const point = new THREE.Vector3();
  root.traverse(mesh => {
    if (!mesh.isMesh) return;
    if (mesh.material?.name?.startsWith('terrain_')) {
      const positions = mesh.geometry.attributes.position;
      for (let i = 0; i < positions.count; i++) {
        point.fromBufferAttribute(positions, i).applyMatrix4(mesh.matrixWorld);
        samples.push(point.x, point.y, point.z);
      }
    } else {
      box.copy(mesh.geometry.boundingBox).applyMatrix4(mesh.matrixWorld);
      for (const x of [box.min.x, box.max.x]) {
        for (const y of [box.min.y, box.max.y]) {
          for (const z of [box.min.z, box.max.z]) samples.push(x, y, z);
        }
      }
    }
  });
  return new Float32Array(samples);
}

function start() {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.5));
  const scene = new THREE.Scene();
  scene.add(new THREE.HemisphereLight(0xffefd6, 0x7a685b, 2));
  const sun = new THREE.DirectionalLight(0xffe6cd, 2.5);
  sun.position.set(4, 9, 5);
  scene.add(sun);

  const camera = new THREE.PerspectiveCamera(46, 1, 0.1, 10000);
  camera.position.set(1, 1, 1);
  const controls = new OrbitControls(camera, canvas);
  controls.enableDamping = false;
  controls.zoomToCursor = true;
  const loader = new GLTFLoader();
  const formatter = new Intl.NumberFormat();
  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
  let model;
  let bounds;
  let framingPoints;
  let swamp;
  let ambientTimer;
  let queuedRender = false;
  let savedView;
  try {
    savedView = JSON.parse(sessionStorage.getItem(storageKey));
  } catch {
    savedView = null;
  }

  const heldKeys = new Set();
  const flightAngles = new THREE.Euler(0, 0, 0, 'YXZ');
  const travel = new THREE.Vector3();
  const direction = new THREE.Vector3();
  const right = new THREE.Vector3();
  let flying = false;
  let hadPointerLock = false;
  let dragPointer = null;
  let flightFocus = 0;
  let previousFlightFrame = 0;
  let flightSpeed = Number.isFinite(savedView?.flightSpeed)
    ? THREE.MathUtils.clamp(savedView.flightSpeed, 0.1, 10) : 1;

  function render() {
    if (queuedRender) return;
    queuedRender = true;
    requestAnimationFrame(now => {
      queuedRender = false;
      const moving = flying && advanceFlight(now);
      const animating = swamp?.animate(camera.position, reducedMotion.matches ? 0 : now * 0.001, canvas.height);
      renderer.render(scene, camera);
      if (moving) render();
      else if (animating && !reducedMotion.matches && !document.hidden && ambientTimer === undefined) {
        ambientTimer = window.setTimeout(() => {
          ambientTimer = undefined;
          if (!document.hidden) render();
        }, 45);
      }
    });
  }

  function resize() {
    const { clientWidth, clientHeight } = viewport;
    if (!clientWidth || !clientHeight) return;
    renderer.setSize(clientWidth, clientHeight, false);
    camera.aspect = clientWidth / clientHeight;
    camera.updateProjectionMatrix();
    render();
  }

  function saveView() {
    if (!model) return;
    const target = flying ? flightTarget() : controls.target;
    try {
      sessionStorage.setItem(storageKey, JSON.stringify({
        position: camera.position.toArray(),
        target: target.toArray(),
        flightSpeed,
        layers: Object.fromEntries(layers.map(input => [input.value, input.checked])),
      }));
    } catch {
      // The current view remains usable when session storage is disabled.
    }
  }

  function frame(fromAbove = false) {
    if (!bounds) return;
    if (flying) setFlight(false);
    const direction = (fromAbove ? new THREE.Vector3(0, 1, 0.0001) : new THREE.Vector3(0.46, 0.72, 1)).normalize();
    const side = new THREE.Vector3().crossVectors(camera.up, direction).normalize();
    const up = new THREE.Vector3().crossVectors(direction, side);
    const vertical = Math.tan(THREE.MathUtils.degToRad(camera.fov / 2));
    const horizontal = vertical * camera.aspect;
    const corner = new THREE.Vector3();
    let distance = 0;
    for (let i = 0; i < framingPoints.length; i += 3) {
      corner.fromArray(framingPoints, i).sub(bounds.center);
      const fit = Math.max(Math.abs(corner.dot(side)) / horizontal, Math.abs(corner.dot(up)) / vertical);
      distance = Math.max(distance, corner.dot(direction) + fit * 1.12);
    }
    controls.target.copy(bounds.center);
    camera.position.copy(bounds.center).addScaledVector(direction.normalize(), distance);
    controls.update();
    saveView();
    render();
  }

  function frameShore() {
    if (!swamp?.shore) return;
    if (flying) setFlight(false);
    camera.position.copy(swamp.shore.eye);
    controls.target.copy(swamp.shore.target);
    controls.update();
    saveView();
    render();
  }

  function flightTarget() {
    return camera.getWorldDirection(new THREE.Vector3()).multiplyScalar(flightFocus).add(camera.position);
  }

  function applyLook(yaw, pitch) {
    flightAngles.y -= yaw;
    const limit = Math.PI / 2 - 0.0001;
    flightAngles.x = THREE.MathUtils.clamp(flightAngles.x - pitch, -limit, limit);
    camera.quaternion.setFromEuler(flightAngles);
  }

  function clearFlightInput() {
    heldKeys.clear();
    previousFlightFrame = 0;
    if (dragPointer !== null && canvas.hasPointerCapture(dragPointer)) canvas.releasePointerCapture(dragPointer);
    dragPointer = null;
  }

  function updateFlightHelp() {
    const lookHelp = document.pointerLockElement === canvas ? 'Mouse to look' : 'Drag or use arrows to look';
    cameraHelp.textContent = flying
      ? `${lookHelp} · WASD move · Q/E descend/ascend · Shift boost · Wheel sets speed · Esc exits`
      : orbitHelp;
    canvas.setAttribute('aria-label', flying ? `Tabora 3D map. ${cameraHelp.textContent}`
      : 'Tabora 3D map. Use arrow keys to orbit, Shift with arrows to pan, and plus or minus to zoom.');
  }

  function adjustSpeed(factor) {
    flightSpeed = THREE.MathUtils.clamp(flightSpeed * factor, 0.1, 10);
    speedOutput.textContent = `${formatter.format(Number(flightSpeed.toFixed(1)))}× speed`;
    saveView();
  }

  function setFlight(enabled) {
    if (!model || enabled === flying) return;
    clearFlightInput();
    if (enabled) {
      flightFocus = Math.min(camera.position.distanceTo(controls.target), bounds.radius * 0.18);
      flightAngles.setFromQuaternion(camera.quaternion);
      flightAngles.z = 0;
    } else {
      controls.target.copy(flightTarget());
    }
    flying = enabled;
    controls.enabled = !enabled;
    fly.setAttribute('aria-pressed', String(enabled));
    viewport.toggleAttribute('data-flying', enabled);
    aim.hidden = !enabled;
    speedOutput.hidden = !enabled;
    if (enabled) {
      canvas.focus({ preventScroll: true });
      adjustSpeed(1);
      try {
        canvas.requestPointerLock?.()?.catch(() => {});
      } catch {
        // Drag and keyboard look are available without pointer lock.
      }
    } else {
      if (document.pointerLockElement === canvas) document.exitPointerLock();
      controls.update();
      saveView();
    }
    updateFlightHelp();
    render();
  }

  function advanceFlight(now) {
    const axis = (positive, negative) => Number(heldKeys.has(positive)) - Number(heldKeys.has(negative));
    const strafe = axis('KeyD', 'KeyA');
    const forward = axis('KeyW', 'KeyS');
    const rise = Number(heldKeys.has('KeyE') || heldKeys.has('Space')) - Number(heldKeys.has('KeyQ'));
    const yaw = axis('ArrowRight', 'ArrowLeft');
    const pitch = axis('ArrowDown', 'ArrowUp');
    if (!(strafe || forward || rise || yaw || pitch)) {
      previousFlightFrame = 0;
      return false;
    }
    const seconds = previousFlightFrame ? Math.min((now - previousFlightFrame) / 1000, 0.12) : 1 / 60;
    previousFlightFrame = now;
    if (yaw || pitch) applyLook(yaw * seconds * 1.6, pitch * seconds * 1.6);
    if (strafe || forward || rise) {
      const boost = heldKeys.has('ShiftLeft') || heldKeys.has('ShiftRight') ? 4 : 1;
      const distance = bounds.radius * 0.32 * flightSpeed * boost * seconds;
      direction.set(0, 0, -1).applyQuaternion(camera.quaternion);
      right.set(1, 0, 0).applyQuaternion(camera.quaternion);
      travel.set(0, rise, 0).addScaledVector(direction, forward).addScaledVector(right, strafe);
      camera.position.addScaledVector(travel.normalize(), distance);
    }
    return true;
  }

  function applyLayers() {
    for (const input of layers) {
      const group = model?.getObjectByName(input.value);
      input.disabled = !group;
      if (group) group.visible = input.checked;
    }
    saveView();
    render();
  }

  function dispose(object) {
    const geometries = new Set();
    const materials = new Set();
    const textures = new Set();
    const images = new Set();
    object.traverse(node => {
      if (node.isInstancedMesh) node.dispose();
      if (node.geometry) geometries.add(node.geometry);
      if (node.material) [].concat(node.material).forEach(material => materials.add(material));
      if (node.isInstancedMesh) node.dispose();
    });
    for (const material of materials) {
      for (const value of Object.values(material)) {
        if (value?.isTexture) textures.add(value);
      }
      material.dispose();
    }
    for (const texture of textures) {
      if (texture.source.data?.close) images.add(texture.source.data);
      texture.dispose();
    }
    for (const image of images) image.close();
    for (const geometry of geometries) geometry.dispose();
  }

  async function load() {
    reload.disabled = true;
    report(model ? 'Reloading map…' : 'Reading map…');
    let next;
    try {
      const response = await fetch('/tabora_level.glb', { cache: 'no-store' });
      if (!response.ok) throw new Error(`Map request returned ${response.status}`);
      const gltf = await loader.parseAsync(await response.arrayBuffer(), location.origin + '/');
      next = gltf.scene;
      const box = new THREE.Box3().setFromObject(next);
      if (box.isEmpty()) throw new Error('The map has no visible geometry');
      const nextFramingPoints = frameSamples(next);
      const nextSwamp = addSwampWorld(next);
      let triangles = 0;
      next.traverse(object => {
        if (!object.isMesh) return;
        const geometry = object.geometry;
        triangles += (geometry.index?.count ?? geometry.attributes.position.count) * (object.isInstancedMesh ? object.count : 1) / 3;
      });

      const previous = model;
      const previousSwamp = swamp;
      bounds = box.getBoundingSphere(new THREE.Sphere());
      framingPoints = nextFramingPoints;
      model = next;
      swamp = nextSwamp;
      scene.add(model);
      if (previous) {
        scene.remove(previous);
        dispose(previous);
        previousSwamp?.dispose();
      }
      camera.near = Math.max(bounds.radius / 10000, 0.001);
      camera.far = bounds.radius * 100;
      camera.updateProjectionMatrix();
      controls.minDistance = camera.near * 4;
      controls.maxDistance = bounds.radius * 20;

      if (!previous) {
        for (const input of layers) input.checked = savedView?.layers?.[input.value] ?? true;
        if ([savedView?.position, savedView?.target].every(value => Array.isArray(value) && value.length === 3 && value.every(Number.isFinite))) {
          camera.position.fromArray(savedView.position);
          controls.target.fromArray(savedView.target);
          controls.update();
        } else if (swamp.shore) frameShore();
        else frame();
      }
      applyLayers();
      message.hidden = true;
      overview.disabled = false;
      shoreView.disabled = !swamp.shore;
      topView.disabled = false;
      fly.disabled = false;
      report(`${formatter.format(Math.round(triangles))} triangles`);
    } catch (error) {
      if (next && next !== model) dispose(next);
      console.error(error);
      report('Map could not be loaded', true);
      if (!model) message.textContent = 'Map could not be loaded. Select Reload map to retry.';
    } finally {
      reload.disabled = false;
    }
  }

  canvas.addEventListener('keydown', event => {
    if (flying || !model || !['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', '+', '=', '-'].includes(event.key)) return;
    event.preventDefault();
    const offset = camera.position.clone().sub(controls.target);
    const horizontal = Number(event.key === 'ArrowRight') - Number(event.key === 'ArrowLeft');
    const vertical = Number(event.key === 'ArrowUp') - Number(event.key === 'ArrowDown');
    if (event.key === '+' || event.key === '=' || event.key === '-') {
      offset.multiplyScalar(event.key === '-' ? 1.12 : 1 / 1.12);
    } else if (event.shiftKey) {
      const step = offset.length() * 0.035;
      const right = new THREE.Vector3().setFromMatrixColumn(camera.matrixWorld, 0);
      const up = new THREE.Vector3().setFromMatrixColumn(camera.matrixWorld, 1);
      controls.target.addScaledVector(right, horizontal * step).addScaledVector(up, vertical * step);
    } else {
      const spherical = new THREE.Spherical().setFromVector3(offset);
      spherical.theta += horizontal * 0.075;
      spherical.phi -= vertical * 0.075;
      offset.setFromSpherical(spherical.makeSafe());
    }
    camera.position.copy(controls.target).add(offset);
    controls.update();
    saveView();
  });

  fly.addEventListener('click', () => setFlight(!flying));
  document.addEventListener('pointerlockchange', () => {
    const locked = document.pointerLockElement === canvas;
    if (locked && !flying) document.exitPointerLock();
    if (!locked && hadPointerLock && flying) setFlight(false);
    hadPointerLock = locked;
    updateFlightHelp();
  });
  canvas.addEventListener('pointerdown', event => {
    if (!flying || document.pointerLockElement === canvas || event.button !== 0) return;
    canvas.focus({ preventScroll: true });
    dragPointer = event.pointerId;
    canvas.setPointerCapture(dragPointer);
  });
  canvas.addEventListener('lostpointercapture', event => {
    if (event.pointerId === dragPointer) {
      dragPointer = null;
      saveView();
    }
  });
  function mouseLook(event) {
    applyLook(event.movementX * 0.0023, event.movementY * 0.0023);
    render();
  }
  document.addEventListener('pointermove', event => {
    if (flying && document.pointerLockElement !== canvas && event.pointerId === dragPointer) mouseLook(event);
  });
  document.addEventListener('mousemove', event => {
    if (flying && document.pointerLockElement === canvas) mouseLook(event);
  });
  canvas.addEventListener('wheel', event => {
    if (!flying || event.deltaY === 0) return;
    event.preventDefault();
    adjustSpeed(event.deltaY < 0 ? 1.25 : 1 / 1.25);
  }, { passive: false });
  document.addEventListener('keydown', event => {
    if (!flying || (document.activeElement !== canvas && document.pointerLockElement !== canvas)) return;
    if (event.key === 'Escape') {
      setFlight(false);
      fly.focus();
    } else if (flightKeys.has(event.code) && !event.ctrlKey && !event.metaKey && !event.altKey) {
      event.preventDefault();
      heldKeys.add(event.code);
      render();
    }
  });
  document.addEventListener('keyup', event => {
    if (!heldKeys.delete(event.code)) return;
    render();
    saveView();
  });
  canvas.addEventListener('blur', clearFlightInput);
  window.addEventListener('blur', clearFlightInput);

  controls.addEventListener('change', render);
  controls.addEventListener('end', saveView);
  window.addEventListener('pagehide', saveView);
  document.addEventListener('visibilitychange', () => { if (!document.hidden) render(); });
  reducedMotion.addEventListener('change', render);
  reload.addEventListener('click', load);
  overview.addEventListener('click', () => frame());
  shoreView.addEventListener('click', frameShore);
  topView.addEventListener('click', () => frame(true));
  layers.forEach(input => input.addEventListener('change', applyLayers));
  new ResizeObserver(resize).observe(viewport);
  resize();
  load();
}

try {
  start();
} catch (error) {
  console.error(error);
  message.textContent = 'This map needs a browser with WebGL support.';
  report('3D view unavailable', true);
}
