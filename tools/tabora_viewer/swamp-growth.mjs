import * as THREE from 'three';
import { seededRandom } from './swamp-layout.mjs';

const white = new THREE.Color(0xffffff);
const foliageTints = [0xb4f3e7, 0xb2d4f2, 0xe0dcc0, 0x9effc3].map(hex => new THREE.Color(hex));
const mushroomTints = [0xc68eff, 0x99ffda, 0x95e6ff, 0xff9ed1, 0xe2ff9e].map(hex => new THREE.Color(hex));
const lanternGold = new THREE.Color(0xffc475);
const moonWhite = new THREE.Color(0xe6fff0);

function paintVertices(geometry, paint) {
  const positions = geometry.attributes.position;
  const colors = new Float32Array(positions.count * 3);
  const point = new THREE.Vector3();
  for (let index = 0; index < positions.count; index++) {
    point.fromBufferAttribute(positions, index);
    paint(point, index).toArray(colors, index * 3);
    positions.setXYZ(index, point.x, point.y, point.z);
  }
  geometry.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  return geometry;
}

function cypressForm(seed) {
  const random = seededRandom(seed);
  const positions = [], colors = [], indices = [];
  const crowns = [];
  const dark = new THREE.Color(0x162e32);
  const bark = new THREE.Color(0x567666);
  const tone = new THREE.Color();
  const axis = new THREE.Vector3(), side = new THREE.Vector3(), face = new THREE.Vector3();
  const node = new THREE.Vector3(), before = new THREE.Vector3(), after = new THREE.Vector3();
  const across = new THREE.Vector3(1, 0, 0);
  const forward = new THREE.Vector3(0, 0, 1);

  function limb(stations, sides) {
    const first = positions.length / 3;
    for (let index = 0; index < stations.length; index++) {
      const [x, y, z, radius] = stations[index];
      before.fromArray(stations[Math.max(0, index - 1)]);
      after.fromArray(stations[Math.min(stations.length - 1, index + 1)]);
      axis.subVectors(after, before).normalize();
      side.crossVectors(axis, Math.abs(axis.x) < 0.78 ? across : forward).normalize();
      face.crossVectors(axis, side).normalize();
      for (let ring = 0; ring < sides; ring++) {
        const theta = ring * Math.PI * 2 / sides;
        const rib = radius * (0.86 + 0.19 * Math.sin(ring * 3.15 + index * 0.66));
        node.set(x, y, z).addScaledVector(side, rib * Math.cos(theta)).addScaledVector(face, rib * Math.sin(theta));
        positions.push(...node.toArray());
        const light = Math.max(0, (node.z - z - (node.x - x) * 0.55) / radius);
        tone.copy(dark).lerp(bark, (0.17 + light * 0.48 + random() * 0.14) * (y < 0 ? 0.75 : 1));
        colors.push(...tone.toArray());
        if (index === 0) continue;
        const a = first + (index - 1) * sides + ring;
        const b = first + (index - 1) * sides + (ring + 1) % sides;
        indices.push(a, b, a + sides, b, b + sides, a + sides);
      }
    }
  }

  const lean = (random() - 0.5) * 6.2;
  const bend = (random() - 0.5) * 3.9;
  limb([[0, -1.9, 0, 2.5], [0, 0.45, 0, 2.15], [bend, 4.8, -0.9, 1.34],
    [bend * 1.1, 9.7, 0.45, 1.03], [lean * 0.45, 14.5, 1.3, 0.70],
    [lean, 19.8, 1.7, 0.44], [lean + 0.75, 24.2, 0.5, 0.06]], 9);
  for (let root = 0; root < 6; root++) {
    const angle = root * 1.05 + random() * 0.36;
    const x = Math.cos(angle), z = Math.sin(angle);
    const length = 4.4 + random() * 3.9;
    limb([[x * 0.6, 2.15, z * 0.6, 0.78], [x * 2.1, 0.55, z * 2.1, 0.70],
      [x * 3.8, 0.45 + random() * 0.55, z * 3.8, 0.43], [x * length, -0.85, z * length, 0.08]], 6);
  }
  for (let branch = 0; branch < 5; branch++) {
    const angle = branch * 2.39 + random() * 0.53;
    const x = Math.cos(angle), z = Math.sin(angle);
    const reach = 5 + random() * 4.4;
    const y = 9.8 + branch * 1.55 + random() * 1.8;
    const endX = x * reach + bend, endZ = z * reach, endY = y + 3.3 + random() * 1.8;
    limb([[bend * 0.55, y - 1.5, 0.35, 0.67], [x * 3.6 + bend, y + 1.7, z * 3.6, 0.51],
      [endX, endY, endZ, 0.26], [endX - z * 2.1, endY + 1.65, endZ + x * 2.1, 0.045]], 6);
    limb([[x * 2.8 + bend, y + 1.4, z * 2.8, 0.33], [endX + z * 1.7, endY - 0.65, endZ - x * 1.7, 0.15],
      [endX + z * 2.6, endY + 0.6, endZ - x * 2.6, 0.035]], 5);
    crowns.push({ x: endX, y: endY, z: endZ, radius: 3.6 + random() * 2.45 });
  }
  crowns.push({ x: lean, y: 23, z: 0.7, radius: 5 });
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  geometry.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
  geometry.setIndex(indices);
  return { geometry, crowns };
}

function vegetationForms() {
  const canopyShade = new THREE.Color(0x11353a);
  const canopyRim = new THREE.Color(0x719374);
  const capTop = new THREE.Color(0xf1e9ff);
  const capShade = new THREE.Color(0x4f478b);
  const stalkBase = new THREE.Color(0x2e4144);
  const stalkTop = new THREE.Color(0xbc988d);
  const bladeShade = new THREE.Color(0x162e34);
  const bladeTip = new THREE.Color(0x9bc998);
  const padShade = new THREE.Color(0x335a44);
  const padTip = new THREE.Color(0x91bf72);
  const leafPetal = new THREE.Color(0xbe78c1);
  const petalLight = new THREE.Color(0xffe8d1);
  const capProfile = [[0, -0.13], [0.32, -0.10], [0.73, -0.055], [1, 0.06], [0.91, 0.20],
    [0.66, 0.48], [0.29, 0.64], [0, 0.70]];
  return {
    crown: paintVertices(new THREE.IcosahedronGeometry(1, 2), point => {
      const { x, y, z } = point;
      const lump = 0.95 + 0.16 * Math.sin(x * 8.4 + y * 6.4) * Math.cos(z * 8.9 - y * 3.2);
      point.multiplyScalar(lump);
      const mottled = 0.15 * Math.sin(x * 19.6) * Math.cos(z * 13.9 - y * 7.0);
      return canopyShade.clone().lerp(canopyRim, THREE.MathUtils.clamp((y + z * 0.26 - x * 0.38) * 0.36 + 0.37 + mottled, 0, 1));
    }),
    frond: paintVertices(new THREE.PlaneGeometry(1, 1, 1, 7).translate(0, -0.5, 0), point => {
      const progress = -point.y;
      point.x = point.x * (1 - 0.96 * progress) + Math.sin(progress * 4.7) * 0.52;
      point.z = progress * progress * 0.23;
      return bladeShade.clone().lerp(bladeTip, 0.20 + progress * 0.58);
    }),
    cap: paintVertices(new THREE.LatheGeometry(capProfile.map(([x, y]) => new THREE.Vector2(x, y)), 18), point => {
      const theta = Math.atan2(point.z, point.x);
      const rim = Math.hypot(point.x, point.z);
      if (point.y < 0.1) {
        return capTop.clone().multiplyScalar(0.69 + 0.31 * Math.cos(theta * 6) ** 2);
      }
      const ring = 0.21 * Math.cos(rim * 24 + Math.sin(theta * 5) * 1.18);
      return capShade.clone().lerp(capTop, 0.42 + point.y * 0.53 + ring);
    }),
    stalk: paintVertices(new THREE.CylinderGeometry(0.105, 0.213, 1, 8, 4).translate(0, 0.5, 0), point => {
      point.x += Math.sin(point.y * Math.PI) * 0.11;
      return stalkBase.clone().lerp(stalkTop, point.y * 0.77 + 0.14);
    }),
    reed: paintVertices(new THREE.PlaneGeometry(1, 1, 1, 5).translate(0, 0.5, 0), point => {
      const tip = point.y;
      point.x = point.x * (1 - 0.99 * tip) + tip ** 2 * 1.66;
      point.z = tip ** 2 * 0.31;
      return bladeShade.clone().lerp(bladeTip, (tip + 0.12) ** 1.35 * 0.85);
    }),
    pad: paintVertices(new THREE.CircleGeometry(1, 28, 0.3, Math.PI * 2 - 0.59).rotateX(-Math.PI / 2), (point, i) => {
      if (i === 0) return padTip;
      point.z *= 0.84;
      point.y = 0.08 + 0.025 * Math.cos(i * 0.98);
      return padShade.clone().lerp(padTip, i % 3 === 0 ? 0.64 : 0.27);
    }),
    petal: paintVertices(new THREE.SphereGeometry(1, 9, 5).scale(0.29, 0.13, 0.72).translate(0, 0.13, 0.6), point => {
      point.y += 0.15 * point.z ** 2;
      return leafPetal.clone().lerp(petalLight, 0.2 + point.z * 0.53);
    }),
    seed: paintVertices(new THREE.IcosahedronGeometry(1, 1), point => moonWhite.clone().multiplyScalar(0.79 + (point.y + 1) * 0.105)),
  };
}

export function dressMarsh(habitat, group, shade) {
  const random = seededRandom(9234716);
  const form = new THREE.Object3D();
  const forms = vegetationForms();
  const treeForms = [137, 262, 481].map(cypressForm);
  const trees = treeForms.map(() => []);
  const pieces = Object.fromEntries(Object.keys(forms).map(key => [key, []]));
  const lights = [];
  const spills = [];

  function emit(batch, x, y, z, sx, sy, sz, color = white, yaw = random() * Math.PI * 2, lean = 0) {
    form.position.set(x, y, z);
    form.rotation.set(lean, yaw, 0, 'YXZ');
    form.scale.set(sx, sy, sz);
    form.updateMatrix();
    batch.push({ matrix: form.matrix.clone(), color });
  }

  function glow(x, y, z, color, size, opacity, drift = 0) {
    lights.push({ position: new THREE.Vector3(x, y, z), color, size, opacity, drift });
  }

  function addTree(x, y, z, scale, sparse) {
    const variant = Math.floor(random() * treeForms.length);
    const yaw = random() * Math.PI * 2;
    const sin = Math.sin(yaw), cos = Math.cos(yaw);
    const tint = foliageTints[Math.floor(random() * foliageTints.length)];
    emit(trees[variant], x, y, z, scale, scale, scale, tint, yaw);
    for (const crown of treeForms[variant].crowns) {
      if (sparse && random() < 0.76) continue;
      const cx = x + (crown.x * cos + crown.z * sin) * scale;
      const cz = z + (crown.z * cos - crown.x * sin) * scale;
      const cy = y + crown.y * scale;
      const size = crown.radius * scale;
      emit(pieces.crown, cx, cy + size * 0.22, cz, size * 1.18, size * (0.41 + random() * 0.29), size, tint);
      for (let i = 0; i < 4; i++) {
        const angle = random() * Math.PI * 2;
        const dx = Math.cos(angle) * size * (0.41 + random() * 0.51);
        const dz = Math.sin(angle) * size * (0.45 + random() * 0.49);
        const length = scale * (1.1 + random() * 4.1);
        emit(pieces.frond, cx + dx, cy - size * 0.14, cz + dz, scale * (0.58 + random()), length, scale, tint, angle);
      }
    }
    if (random() < 0.24) {
      const hue = random() < 0.40 ? lanternGold : mushroomTints[1];
      const tip = y + scale * (7.8 + random() * 3.6);
      const px = x + Math.cos(yaw) * scale * 2.5;
      const pz = z + Math.sin(yaw) * scale * 2.5;
      emit(pieces.frond, px, tip + scale * 3.2, pz, scale * 0.27, scale * 3.2, scale * 0.15, tint, yaw);
      emit(pieces.seed, px, tip, pz, scale * 0.30, scale * 0.54, scale * 0.30, hue, yaw, 0.18);
      glow(px, tip, pz, hue, scale * 7.3, 0.86);
      spills.push({ x: px, y: tip - 2, z: pz, color: hue, radius: scale * 12, power: 0.27 });
    }
  }

  function reeds(x, y, z, size) {
    for (let i = 0; i < 7; i++) {
      const tint = foliageTints[Math.floor(random() * foliageTints.length)];
      emit(pieces.reed, x + (random() - 0.5) * size, y - 0.16, z + (random() - 0.5) * size,
        size * (0.09 + random() * 0.15), size * (0.47 + random() * 0.96), size * 0.55, tint);
    }
  }

  function colony(x, y, z, size, paletteIndex) {
    const tint = mushroomTints[paletteIndex % mushroomTints.length];
    for (let i = 0; i < 7; i++) {
      const angle = random() * 2 * Math.PI;
      const spread = i === 0 ? 0 : size * (0.41 + random() * 1.22);
      const px = x + Math.cos(angle) * spread, pz = z + Math.sin(angle) * spread;
      const patch = habitat.sample(px, pz);
      const base = patch && Math.abs(patch.height - y) < size * 1.3 ? patch.height - 0.13 : y - 0.28;
      const cap = size * (i === 0 ? 0.88 : 0.20 + random() * 0.48);
      const stalk = cap * (0.86 + random() * 1.03);
      const lean = (random() - 0.5) * 0.44;
      emit(pieces.stalk, px, base, pz, cap, stalk, cap, white, angle, lean);
      const tx = px + Math.sin(angle) * -Math.sin(lean) * stalk;
      const tz = pz + Math.cos(angle) * -Math.sin(lean) * stalk;
      const ty = base + Math.cos(lean) * stalk;
      emit(pieces.cap, tx, ty, tz, cap, cap * 0.88, cap, tint, angle, lean * 1.1);
      if (i < 3) glow(tx, ty + cap * 0.25, tz, tint, cap * 7.7, i === 0 ? 0.90 : 0.54);
    }
    spills.push({ x, y: y + size * 0.78, z, color: tint, radius: 4.0 + size * 3.7, power: 0.42 });
    if (random() < 0.49) {
      glow(x + (random() - 0.5) * size * 4, y + 3 + random() * 6, z + (random() - 0.5) * size * 4,
        random() < 0.31 ? lanternGold : tint, 0.55 + random() * 0.50, 0.78, 0.7 + random() * 2);
    }
  }

  function waterLily(x, surface, z, size, bloom) {
    emit(pieces.pad, x, surface + 0.075, z, size, size * 0.28, size, random() < 0.18 ? white : foliageTints[0]);
    if (!bloom) return;
    const scale = size * (0.40 + random() * 0.23);
    const y = surface + 0.23;
    const phase = random() * Math.PI;
    for (let i = 0; i < 8; i++) {
      emit(pieces.petal, x, y, z, scale, scale, scale, i % 2 === 0 ? mushroomTints[0] : white, phase + i * Math.PI / 4);
    }
    emit(pieces.seed, x, y + scale * 0.16, z, scale * 0.25, scale * 0.19, scale * 0.25, lanternGold);
    glow(x, y + scale * 0.22, z, mushroomTints[3], scale * 5.8, 0.70);
    spills.push({ x, y, z, color: mushroomTints[3], radius: scale * 5.2, power: 0.27 });
  }

  function openGround(x, z, slope = 0.55) {
    const point = habitat.sample(x, z);
    if (!point || point.blocked || point.slope < slope) return null;
    if (x > 167 && x < 286 && z > 153 && z < 279 && point.height < 72) return null;
    return point;
  }

  const { bounds, pools, width, xAt, zAt, pitch } = habitat;
  for (let row = bounds.min.z + 6; row < bounds.max.z; row += 16.8) {
    for (let col = bounds.min.x + 6; col < bounds.max.x; col += 16.8) {
      const x = col + (random() - 0.5) * 12, z = row + (random() - 0.5) * 12;
      const ground = openGround(x, z);
      if (!ground) continue;
      const depth = ground.water - ground.height;
      const thicket = Math.sin(x * 0.035 + Math.sin(z * 0.022)) * Math.cos(z * 0.029 - x * 0.011);
      if (depth < 3.3 && random() < 0.44 + 0.31 * thicket) {
        const scale = 0.58 + random() ** 1.18 * 0.90;
        addTree(x, ground.height - 0.46, z, scale, random() < 0.145);
      }
      if (!Number.isFinite(ground.water) && random() < 0.30) {
        colony(x + 1.6, ground.height, z - 0.7, 0.68 + random() * 1.40, Math.floor(random() * mushroomTints.length));
        if (random() < 0.43) reeds(x - 1.3, ground.height, z + 1, 1.1 + random() * 1.35);
      }
    }
  }

  for (const pool of pools) {
    const banks = [];
    const attempts = Math.floor(THREE.MathUtils.clamp(pool.cells.length / 11, 65, 520));
    for (let i = 0; i < attempts; i++) {
      const cell = pool.cells[Math.floor(random() * pool.cells.length)];
      const x = xAt(cell % width), z = zAt(Math.floor(cell / width));
      const angle = random() * Math.PI * 2;
      const dx = Math.cos(angle), dz = Math.sin(angle);
      const bankRange = pitch * (1.7 + random() * 2.6);
      const bankX = x + dx * bankRange, bankZ = z + dz * bankRange;
      const bank = openGround(bankX, bankZ, 0.58);
      if (bank && !Number.isFinite(bank.water) && Math.abs(bank.height - pool.surface) < 5.8 &&
          !banks.some(([px, pz]) => Math.hypot(px - bankX, pz - bankZ) < 10.5)) {
        banks.push([bankX, bankZ]);
        reeds(bankX, bank.height, bankZ, 1.65 + random() * 2);
        if (random() < 0.76) colony(bankX, bank.height, bankZ, 0.94 + random() * 2.35, Math.floor(random() * 5));
        if (random() < 0.13) addTree(bankX, bank.height - 0.5, bankZ, 0.85 + random() * 0.65, false);
        glow(x + dx * 2, pool.surface + 1 + random() * 7.5, z + dz * 2,
          random() < 0.51 ? lanternGold : mushroomTints[1], 0.43 + random() * 0.85, 0.79, 1 + random() * 2.2);
      }
      // Drifts of pads track the shallow margins and open pockets along the shore.
      const depth = pool.surface - habitat.heights[cell];
      const grouping = Math.sin(x * 0.14 + z * 0.095) + Math.sin(z * 0.15 - x * 0.09);
      if (depth > 0.20 && depth < 5.7 && grouping > -0.26 && random() < 0.55) {
        waterLily(x + (random() - 0.5) * pitch, pool.surface, z + (random() - 0.5) * pitch,
          0.58 + random() * (i % 19 === 0 ? 2.18 : 1.21), random() < 0.23);
      }
    }
  }

  // A small drift of blooms marks the foreground of the western shore overlook.
  for (const [x, z, size] of [[-181, -84, 2.09], [-177, -86, 1.33], [-183.5, -88.6, 1.53]]) {
    const point = habitat.sample(x, z);
    if (point && Number.isFinite(point.water) && point.water - point.height > 0.32) {
      waterLily(x, point.water, z, size, true);
    }
  }

  function finish(geometry, data, side, style) {
    if (!data.length) {
      geometry.dispose();
      return;
    }
    const material = new THREE.MeshBasicMaterial({ vertexColors: true, side });
    shade(material, style);
    // A view near the water only sends the nearby groves and flower beds to the GPU.
    const tiles = new Map();
    for (const entry of data) {
      const x = entry.matrix.elements[12], z = entry.matrix.elements[14];
      const key = `${Math.floor(x / 144)},${Math.floor(z / 144)}`;
      if (!tiles.has(key)) tiles.set(key, []);
      tiles.get(key).push(entry);
    }
    for (const tile of tiles.values()) {
      const mesh = new THREE.InstancedMesh(geometry, material, tile.length);
      tile.forEach(({ matrix, color }, index) => {
        mesh.setMatrixAt(index, matrix);
        mesh.setColorAt(index, color);
      });
      mesh.computeBoundingSphere();
      group.add(mesh);
    }
  }

  treeForms.forEach(({ geometry }, i) => finish(geometry, trees[i], THREE.DoubleSide, 'wood'));
  for (const [part, geometry] of Object.entries(forms)) {
    const side = ['cap', 'frond', 'reed'].includes(part) ? THREE.DoubleSide : THREE.FrontSide;
    finish(geometry, pieces[part], side, part === 'crown' ? 'canopy' : 'growth');
  }
  return { lights, spills };
}
