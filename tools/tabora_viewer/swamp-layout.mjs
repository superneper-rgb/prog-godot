import * as THREE from 'three';

// Tabora's broad upper shelf and the mouth of its lower passage sit at different elevations.
// Each pool uses a local waterline, with its shoreline taken from the terrain beneath it.
const poolSites = [
  { x: -140, z: -248, width: 151, depth: 88, shelf: [151, 205], fill: 0.54 },
  { x: 126, z: -232, width: 111, depth: 125, shelf: [150, 205], fill: 0.53 },
  { x: -215, z: -53, width: 130, depth: 116, shelf: [143, 207], fill: 0.60 },
  { x: 158, z: -32, width: 117, depth: 120, shelf: [150, 209], fill: 0.62 },
  { x: -166, z: 122, width: 90, depth: 100, shelf: [147, 204], fill: 0.51 },
  { x: 141, z: 127, width: 78, depth: 75, shelf: [151, 200], fill: 0.59 },
  { x: 177, z: 316, width: 39, depth: 36, shelf: [45, 86], fill: 0.38, inset: 4.5 },
];

export function seededRandom(seed) {
  return () => {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
    return seed / 4294967296;
  };
}

export function makeHabitat(terrain, structures) {
  const bounds = new THREE.Box3().setFromObject(terrain);
  const pitch = Math.max(2.25, Math.max(bounds.max.x - bounds.min.x, bounds.max.z - bounds.min.z) / 420);
  const x0 = Math.floor(bounds.min.x / pitch) * pitch;
  const z0 = Math.floor(bounds.min.z / pitch) * pitch;
  const width = Math.ceil((bounds.max.x - x0) / pitch) + 1;
  const rows = Math.ceil((bounds.max.z - z0) / pitch) + 1;
  const count = width * rows;
  const heights = new Float32Array(count).fill(-Infinity);
  const slopes = new Float32Array(count);
  const reserved = new Uint8Array(count);
  const water = new Float32Array(count).fill(-Infinity);
  const point = new THREE.Vector3();
  const xAt = column => x0 + column * pitch;
  const zAt = row => z0 + row * pitch;

  function range(minX, maxX, minZ, maxZ) {
    return [
      Math.max(0, Math.ceil((minX - x0) / pitch)),
      Math.min(width - 1, Math.floor((maxX - x0) / pitch)),
      Math.max(0, Math.ceil((minZ - z0) / pitch)),
      Math.min(rows - 1, Math.floor((maxZ - z0) / pitch)),
    ];
  }

  terrain.traverse(mesh => {
    if (!mesh.isMesh) return;
    const position = mesh.geometry.attributes.position;
    const index = mesh.geometry.index?.array;
    const vertices = new Float32Array(position.count * 3);
    for (let i = 0; i < position.count; i++) {
      point.fromBufferAttribute(position, i).applyMatrix4(mesh.matrixWorld).toArray(vertices, i * 3);
    }
    for (let i = 0, end = index?.length ?? position.count; i < end; i += 3) {
      const a = (index ? index[i] : i) * 3;
      const b = (index ? index[i + 1] : i + 1) * 3;
      const c = (index ? index[i + 2] : i + 2) * 3;
      const ax = vertices[a], ay = vertices[a + 1], az = vertices[a + 2];
      const bx = vertices[b], by = vertices[b + 1], bz = vertices[b + 2];
      const cx = vertices[c], cy = vertices[c + 1], cz = vertices[c + 2];
      const area = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz);
      if (Math.abs(area) < 1e-5) continue;
      const [left, right, near, far] = range(
        Math.min(ax, bx, cx), Math.max(ax, bx, cx), Math.min(az, bz, cz), Math.max(az, bz, cz),
      );
      const nx = (by - ay) * (cz - az) - (bz - az) * (cy - ay);
      const nz = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
      const upright = Math.abs(area) / Math.hypot(nx, area, nz);
      for (let row = near; row <= far; row++) {
        const dz = zAt(row) - cz;
        for (let col = left; col <= right; col++) {
          const dx = xAt(col) - cx;
          const u = ((bz - cz) * dx + (cx - bx) * dz) / area;
          const v = ((cz - az) * dx + (ax - cx) * dz) / area;
          const w = 1 - u - v;
          if (Math.min(u, v, w) < -1e-6) continue;
          const slot = row * width + col;
          const y = u * ay + v * by + w * cy;
          if (y >= heights[slot]) {
            heights[slot] = y;
            slopes[slot] = upright;
          }
        }
      }
    }
  });

  const box = new THREE.Box3();
  const size = new THREE.Vector3();
  for (const object of structures?.children ?? []) {
    box.setFromObject(object).getSize(size);
    if (size.y < 3.5 || Math.max(size.x, size.z) > 94) continue;
    const pad = Math.min(5, size.y * 0.35);
    const [left, right, near, far] = range(box.min.x - pad, box.max.x + pad, box.min.z - pad, box.max.z + pad);
    for (let row = near; row <= far; row++) {
      for (let col = left; col <= right; col++) {
        const slot = row * width + col;
        if (heights[slot] > box.min.y - 10 && heights[slot] < box.max.y + 1) reserved[slot] = 1;
      }
    }
  }

  function ellipse(col, row, site) {
    const dx = (xAt(col) - site.x) / site.width;
    const dz = (zAt(row) - site.z) / site.depth;
    const angle = Math.atan2(dz, dx);
    return Math.hypot(dx, dz) < 0.97 + 0.09 * Math.sin(3 * angle + 0.7) + 0.07 * Math.sin(5 * angle - 1.1);
  }

  function fillPool(site) {
    const grid = range(site.x - site.width * 1.15, site.x + site.width * 1.15,
      site.z - site.depth * 1.15, site.z + site.depth * 1.15);
    const [left, right, near, far] = grid;
    const elevations = [];
    const inscribed = new Uint8Array(count);
    const margin = Math.ceil((site.inset ?? 0) / pitch);
    const supports = [-margin, margin, -margin * width, margin * width];
    for (let row = near; row <= far; row++) {
      for (let col = left; col <= right; col++) {
        const slot = row * width + col;
        const height = heights[slot];
        if (height < site.shelf[0] || height > site.shelf[1] || !ellipse(col, row, site)) continue;
        if (margin && (col < margin || col + margin >= width ||
            supports.some(offset => !(Math.abs(heights[slot + offset] - height) < 24)))) continue;
        inscribed[slot] = 1;
        elevations.push(height);
      }
    }
    if (elevations.length < 16) return null;
    elevations.sort((a, b) => a - b);
    const surface = elevations[Math.floor(elevations.length * site.fill)] + 0.55;
    const visited = new Uint8Array(count);
    const mask = new Uint8Array(count);
    const cells = [];
    const queue = [];
    const neighbors = [-width, -1, 1, width];
    for (let row = near; row <= far; row++) {
      for (let col = left; col <= right; col++) {
        const first = row * width + col;
        if (visited[first] || !inscribed[first] || heights[first] >= surface || Number.isFinite(water[first])) continue;
        visited[first] = 1;
        queue.length = 0;
        queue.push(first);
        for (let i = 0; i < queue.length; i++) {
          for (const step of neighbors) {
            const current = queue[i];
            const next = current + step;
            if ((step === -1 && current % width === 0) || (step === 1 && next % width === 0)) continue;
            if (!visited[next] && inscribed[next] && heights[next] < surface && !Number.isFinite(water[next])) {
              visited[next] = 1;
              queue.push(next);
            }
          }
        }
        // Keep the connected pools and larger oxbows, leaving small dips as wet mud.
        if (queue.length < 26) continue;
        for (const slot of queue) {
          cells.push(slot);
          mask[slot] = 1;
          water[slot] = surface;
        }
      }
    }
    if (cells.length === 0) return null;
    return { surface, mask, cells, grid, site };
  }

  const pools = poolSites.map(fillPool).filter(Boolean);

  function sample(x, z) {
    const column = Math.round((x - x0) / pitch);
    const row = Math.round((z - z0) / pitch);
    if (column < 0 || column >= width || row < 0 || row >= rows) return null;
    const slot = row * width + column;
    if (!Number.isFinite(heights[slot])) return null;
    const dx = (x - xAt(column)) / pitch;
    const dz = (z - zAt(row)) / pitch;
    const horizontal = column + Math.sign(dx);
    const right = horizontal >= 0 && horizontal < width ? heights[row * width + horizontal] : -Infinity;
    const forward = heights[(row + Math.sign(dz)) * width + column];
    // Interpolate only within a surface. Nearby cliffs can be an entire shelf higher or lower.
    const grade = slopes[slot] > 0.50 ? 5 : 1;
    const step = (other, amount) => Math.abs(other - heights[slot]) < grade ? (other - heights[slot]) * Math.abs(amount) : 0;
    const height = heights[slot] + step(right, dx) + step(forward, dz);
    return { height, slope: slopes[slot], blocked: reserved[slot] === 1, water: water[slot] };
  }

  function poolGeometry(pool) {
    const positions = [], depth = [], triangles = [];
    const slotVertex = new Map();
    function vertex(slot) {
      if (slotVertex.has(slot)) return slotVertex.get(slot);
      const index = depth.length;
      const y = heights[slot];
      const wet = pool.mask[slot];
      positions.push(xAt(slot % width), pool.surface + 0.035, zAt(Math.floor(slot / width)));
      depth.push(wet ? Math.min(9, pool.surface - y) : Math.max(-3.8, Math.min(-1.1, pool.surface - y)));
      slotVertex.set(slot, index);
      return index;
    }
    const [left, right, near, far] = pool.grid;
    for (let row = Math.max(0, near - 1); row <= Math.min(rows - 2, far); row++) {
      for (let col = Math.max(0, left - 1); col <= Math.min(width - 2, right); col++) {
        const a = row * width + col;
        const b = a + 1, c = a + width, d = c + 1;
        if (!pool.mask[a] && !pool.mask[b] && !pool.mask[c] && !pool.mask[d]) continue;
        triangles.push(vertex(a), vertex(c), vertex(b), vertex(b), vertex(c), vertex(d));
      }
    }
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
    geometry.setAttribute('waterDepth', new THREE.Float32BufferAttribute(depth, 1));
    geometry.setIndex(triangles);
    return geometry;
  }

  return { bounds, pitch, width, rows, xAt, zAt, heights, slopes, water, pools, sample, poolGeometry };
}
