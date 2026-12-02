import * as THREE from 'three';

// World-space stations through the lower passage, from its mouth to the west chamber.
const passage = [
  [260, 166, 8], [259, 181, 15], [262, 195, 16], [265, 213, 15],
  [265, 242, 15], [260, 261, 14], [241, 263, 12], [211, 260, 15], [185, 259, 12],
];
const lowerChannel = [
  [260, 168, 0.2], [260, 174, 5.2], [260, 182, 5.8], [260, 188, 3.7],
  [262.4, 192, 5.6], [264, 199, 7.5], [265, 208, 6.4], [263.5, 218, 8.1],
  [265, 230, 6.3], [263.5, 241, 7.3], [261.8, 249, 7.2], [258, 256, 6.4],
  [252.5, 261, 4.4], [248.5, 262, 0.2],
];
const chamberPool = [
  [242, 263, 0.2], [236, 263, 4.2], [225, 262.5, 6.3], [215, 260, 7.2],
  [205, 256.5, 7.1], [194.5, 258, 5.1], [186.5, 261, 0.2],
];
const lowerWater = 50.25;
const upperWater = 53.20;
const gradeBounds = new THREE.Box3(new THREE.Vector3(169, 43, 153), new THREE.Vector3(286, 69, 282));
const viewingBounds = gradeBounds.clone().expandByVector(new THREE.Vector3(18, 10, 18));

// Values here are linear RGB. The renderer converts the finished shaders to display colors.
export const noiseGLSL = /* glsl */ `
  float swampHash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
  }
  float swampNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(swampHash(i), swampHash(i+vec2(1,0)), f.x),
               mix(swampHash(i+vec2(0,1)), swampHash(i+vec2(1,1)), f.x), f.y);
  }
  float swampCloud(vec2 p) {
    return 0.68*swampNoise(p) + 0.32*swampNoise(p*2.13 + 7.4);
  }
`;

const passageGLSL = /* glsl */ `
  float swampSection(vec2 point, vec2 a, vec2 delta, vec2 widths) {
    float t = clamp(dot(point-a, delta) / dot(delta,delta), 0.0, 1.0);
    return length(point-a-t*delta) / mix(widths.x,widths.y,t);
  }
  float swampFootprint(vec3 point) {
    if (point.x < 169.0 || point.x > 286.0 || point.y < 43.0 || point.y > 69.0 || point.z < 153.0 || point.z > 282.0) return 0.0;
    float distanceFromPath = 4.0;
    ${passage.slice(1).map(([x, z, width], index) => {
      const [ax, az, startWidth] = passage[index];
      const pair = (a, b) => `vec2(${a.toFixed(1)},${b.toFixed(1)})`;
      return `distanceFromPath = min(distanceFromPath, swampSection(point.xz, ${pair(ax, az)}, ${pair(x-ax, z-az)}, ${pair(startWidth, width)}));`;
    }).join('\n')}
    float elevation = smoothstep(43.0,48.0,point.y) * (1.0-smoothstep(64.0,69.0,point.y));
    return (1.0-smoothstep(0.80,1.15,distanceFromPath)) * elevation;
  }
`;

function gradedMaterial(source, time) {
  const material = source.clone();
  const bulb = source.name === 'tie_0059' || source.name === 'tie_0060';
  material.userData.swampTunnelGrade = true;
  material.customProgramCacheKey = () => bulb ? 'swamp-bulb' : 'swamp-rock';
  material.onBeforeCompile = shader => {
    shader.uniforms.swampTime = time;
    shader.vertexShader = 'varying vec3 swampWorld;\n' + shader.vertexShader.replace(
      '#include <project_vertex>',
      '#include <project_vertex>\n swampWorld = (modelMatrix * vec4(transformed, 1.0)).xyz;',
    );
    shader.fragmentShader = /* glsl */ `
      varying vec3 swampWorld;
      uniform float swampTime;
      ${noiseGLSL}
      ${passageGLSL}
    ` + shader.fragmentShader.replace('#include <opaque_fragment>', /* glsl */ `
      float habitat = swampFootprint(swampWorld);
      if (habitat > 0.001) {
        float gray = dot(outgoingLight, vec3(0.22,0.70,0.08));
        vec3 rock = mix(gray*vec3(0.36,0.82,0.78), outgoingLight*vec3(0.41,0.70,0.70), 0.28);
        float ceiling = smoothstep(53.0,61.0,swampWorld.y);
        float damp = exp(-max(0.0,swampWorld.y-50.3)*0.32);
        float moss = swampCloud(swampWorld.xz*0.36 + swampWorld.y*0.24);
        rock += vec3(0.007,0.063,0.044) * damp * (0.26+0.85*moss);
        rock += vec3(0.014,0.009,0.026) * ceiling * (0.3+0.6*moss);
        ${bulb ? /* glsl */ `
          #ifdef USE_MAP
            float illuminated = smoothstep(0.12,0.62,sampledDiffuseColor.r);
            illuminated *= smoothstep(0.05,0.38,sampledDiffuseColor.r-sampledDiffuseColor.b);
            vec3 bulbColor = mix(vec3(0.03,0.39,0.20), vec3(0.43,1.0,0.64), illuminated);
            rock = mix(rock, bulbColor, illuminated);
          #endif
        ` : ''}
        float distanceToEye = length(swampWorld-cameraPosition);
        vec3 midpoint = mix(cameraPosition,swampWorld,0.62);
        float surfaceY = mix(50.4,53.3,1.0-smoothstep(241.0,249.0,midpoint.x));
        float lowMist = exp(-max(midpoint.y-surfaceY,0.0)*0.40);
        float drift = swampCloud(midpoint.xz*vec2(0.18,0.10)+vec2(swampTime*0.09,-swampTime*0.04));
        vec3 mistColor = mix(vec3(0.026,0.037,0.066), vec3(0.024,0.117,0.096), lowMist);
        float mist = (1.0-exp(-distanceToEye*(0.013+lowMist*(0.015+0.014*drift)))) * 0.83;
        outgoingLight = mix(outgoingLight, mix(rock,mistColor,mist), habitat);
      }
      #include <opaque_fragment>
    `);
  };
  return material;
}

// The ribbon banks are inset from the passage walls, so the roots and raised stones
// still break the waterline. Width changes track the original winding floor.
function channelGeometry(stations, height, spread = 1) {
  const positions = [], uv = [], triangles = [];
  const samples = [];
  const path = new THREE.SplineCurve(stations.map(([x, z]) => new THREE.Vector2(x, z)));
  const divisions = (stations.length - 1) * 7;
  for (let i = 0; i <= divisions; i++) {
    const t = i / divisions;
    const center = path.getPoint(t);
    const side = path.getTangent(t);
    const segment = Math.min(stations.length - 2, Math.floor(i / 7));
    const width = THREE.MathUtils.lerp(stations[segment][2], stations[segment + 1][2], i / 7 - segment) * spread;
    samples.push({ center, side, width });
    for (const bank of [-1, 1]) {
      positions.push(center.x + side.y * width * bank, height, center.y - side.x * width * bank);
      uv.push(bank, t);
    }
    if (i > 0) {
      const prev = (i - 1) * 2, next = i * 2;
      triangles.push(prev, next, prev + 1, next, next + 1, prev + 1);
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  geometry.setIndex(triangles);
  return { geometry, samples };
}

const channelVertex = /* glsl */ `
  varying vec3 swampWorld;
  varying vec2 bankUv;
  void main() {
    swampWorld = (modelMatrix*vec4(position,1.0)).xyz;
    bankUv = uv;
    gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.0);
  }
`;

function waterMaterial(time) {
  return new THREE.ShaderMaterial({
    uniforms: { swampTime: time },
    transparent: true,
    depthWrite: false,
    side: THREE.DoubleSide,
    vertexShader: channelVertex,
    fragmentShader: /* glsl */ `
      uniform float swampTime;
      varying vec3 swampWorld;
      varying vec2 bankUv;
      ${noiseGLSL}
      void main() {
        vec2 p = swampWorld.xz;
        float t = swampTime;
        float bank = abs(bankUv.x) + 0.16*swampNoise(p*0.42);
        float edge = (1.0-smoothstep(0.78,1.0,bank)) * smoothstep(0.0,0.055,min(bankUv.y,1.0-bankUv.y));
        if (edge < 0.008) discard;
        vec3 eye = cameraPosition-swampWorld;
        float distanceToEye = length(eye);
        float fresnel = pow(1.0-abs(normalize(eye).y),3.0);
        float murk = swampCloud(p*0.30+vec2(t*0.045,-t*0.030));
        float fine = swampNoise(p*1.8 + vec2(t*0.10,t*0.04));
        float shimmer = pow(0.5+0.5*sin(p.y*1.75+p.x*0.64 + 7.5*murk - t*0.78), 10.0);
        shimmer *= smoothstep(0.35,0.78,fine) * (1.0-smoothstep(18.0,52.0,distanceToEye));
        float rim = smoothstep(0.57,0.91,bank) * (1.0-smoothstep(0.89,1.04,bank));
        vec3 water = mix(vec3(0.006,0.041,0.031), vec3(0.014,0.147,0.108), murk);
        water += vec3(0.020,0.22,0.15) * (0.37*shimmer + 0.32*rim*fine);
        water += vec3(0.016,0.038,0.052) * fresnel;
        water = mix(water, vec3(0.023,0.106,0.092), 1.0-exp(-distanceToEye*0.022));
        gl_FragColor = vec4(water, edge*(0.67+0.20*fresnel));
        #include <colorspace_fragment>
      }
    `,
  });
}

function mistMaterial(time) {
  return new THREE.ShaderMaterial({
    uniforms: { swampTime: time },
    transparent: true,
    depthWrite: false,
    side: THREE.DoubleSide,
    vertexShader: channelVertex,
    fragmentShader: /* glsl */ `
      uniform float swampTime;
      varying vec3 swampWorld;
      varying vec2 bankUv;
      ${noiseGLSL}
      void main() {
        float distanceToEye = length(cameraPosition-swampWorld);
        float edges = (1.0-smoothstep(0.26,1.0,abs(bankUv.x))) * smoothstep(0.0,0.16,min(bankUv.y,1.0-bankUv.y));
        vec2 noisePos = (swampWorld.xz + vec2(swampTime*0.32,swampTime*-0.16))*vec2(0.24,0.15);
        float wisps = smoothstep(0.40,0.85,swampCloud(noisePos + swampWorld.y));
        float opacity = 0.40*edges*wisps*smoothstep(1.8,8.0,distanceToEye);
        gl_FragColor = vec4(0.046,0.175,0.135,opacity);
        #include <colorspace_fragment>
      }
    `,
  });
}

export function softLights(lights, time, height, { falloff = 0.012, maxSize = 96 } = {}) {
  const centers = [], colors = [], diameters = [], opacities = [], motion = [];
  for (const light of lights) {
    centers.push(...light.position.toArray());
    colors.push(...light.color.toArray());
    diameters.push(light.size);
    opacities.push(light.opacity);
    motion.push(light.drift ?? 0);
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(centers, 3));
  geometry.setAttribute('lightColor', new THREE.Float32BufferAttribute(colors, 3));
  geometry.setAttribute('diameter', new THREE.Float32BufferAttribute(diameters, 1));
  geometry.setAttribute('strength', new THREE.Float32BufferAttribute(opacities, 1));
  geometry.setAttribute('drift', new THREE.Float32BufferAttribute(motion, 1));
  const material = new THREE.ShaderMaterial({
    uniforms: { swampTime: time, viewHeight: height, falloff: { value: falloff }, maxSize: { value: maxSize } },
    transparent: true,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
    vertexShader: /* glsl */ `
      attribute vec3 lightColor;
      attribute float diameter;
      attribute float strength;
      attribute float drift;
      uniform float swampTime;
      uniform float viewHeight;
      uniform float falloff;
      uniform float maxSize;
      varying vec3 glowColor;
      varying float glowAlpha;
      varying float core;
      void main() {
        float phase = position.x*0.77 + position.z*0.98;
        float t = swampTime*0.65 + phase;
        vec3 offset = vec3(sin(t), sin(t*0.81), cos(t*0.72));
        vec4 eye = modelViewMatrix*vec4(position+offset*drift,1.0);
        float distanceToEye = max(0.01,-eye.z);
        float pixels = diameter*projectionMatrix[1][1]*viewHeight*0.5/distanceToEye;
        gl_PointSize = clamp(pixels,1.0,maxSize);
        gl_Position = projectionMatrix*eye;
        glowColor = lightColor;
        core = step(0.01,drift);
        glowAlpha = strength*(0.83+0.17*sin(t*1.37))*min(pixels,1.0)*exp(-distanceToEye*falloff);
      }
    `,
    fragmentShader: /* glsl */ `
      varying vec3 glowColor;
      varying float glowAlpha;
      varying float core;
      void main() {
        vec2 p = (gl_PointCoord-0.5)*2.0;
        float r2 = dot(p,p);
        float halo = exp(-5.0*r2)*(1.0-smoothstep(0.60,1.0,r2));
        float dotLight = exp(-56.0*r2)*core;
        gl_FragColor = vec4(glowColor, glowAlpha*(halo*0.68 + dotLight*0.62));
        #include <colorspace_fragment>
      }
    `,
  });
  const points = new THREE.Points(geometry, material);
  points.renderOrder = 4;
  return points;
}

function paintCave(map, time) {
  const materials = new Map();
  const glows = [];
  const worldBox = new THREE.Box3();
  map.traverse(mesh => {
    if (!mesh.isMesh || !mesh.material?.isMeshBasicMaterial) return;
    const geometry = mesh.geometry;
    if (!geometry.boundingBox) geometry.computeBoundingBox();
    worldBox.copy(geometry.boundingBox).applyMatrix4(mesh.matrixWorld);
    if (!gradeBounds.intersectsBox(worldBox)) return;
    const source = mesh.material;
    if (!materials.has(source)) materials.set(source, gradedMaterial(source, time));
    mesh.material = materials.get(source);
    if (source.name !== 'tie_0059' || !mesh.parent.name.startsWith('tie_4073_')) return;
    const position = worldBox.getCenter(new THREE.Vector3());
    const onRoute = passage.slice(1).some(([x,z,width], index) => {
      const [ax,az,startWidth] = passage[index];
      const dx = x-ax, dz = z-az;
      const t = THREE.MathUtils.clamp(((position.x-ax)*dx+(position.z-az)*dz)/(dx*dx+dz*dz),0,1);
      return Math.hypot(position.x-ax-t*dx,position.z-az-t*dz) < THREE.MathUtils.lerp(startWidth,width,t);
    });
    if (!gradeBounds.containsPoint(position) || !onRoute) return;
    glows.push({
      position,
      color: new THREE.Color(0x83ffc7),
      size: THREE.MathUtils.clamp(worldBox.getSize(new THREE.Vector3()).length()*3.6, 0.72, 2.65),
      opacity: 0.50,
    });
  });
  return glows;
}

function addInstances(group, geometry, instances, vertexColors = false) {
  const material = new THREE.MeshBasicMaterial({ vertexColors, side: THREE.DoubleSide });
  const mesh = new THREE.InstancedMesh(geometry, material, instances.length);
  instances.forEach(({ matrix, color }, index) => {
    mesh.setMatrixAt(index, matrix);
    if (color) mesh.setColorAt(index, color);
  });
  group.add(mesh);
}

function tintedGeometry(geometry, colorAtVertex) {
  const colors = [];
  const position = geometry.attributes.position;
  for (let index = 0; index < position.count; index++) {
    colors.push(...colorAtVertex(position, index).toArray());
  }
  geometry.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
  return geometry;
}

function dressBanks(group, samples, time, height) {
  // The tall clusters frame the approach from each bank. Smaller colonies mark the bend.
  const colonies = [
    [257.5, 50.0, 193.8, 1.15], [269.2, 49.98, 195.4, 1.38], [258.1, 50.0, 201.6, 0.60],
    [270.4, 50.0, 207.5, 1.05], [257.4, 50.0, 211.2, 0.92], [271.0, 50.0, 218.1, 0.86],
    [259.9, 50.0, 225.5, 0.74], [270.7, 50.0, 234.0, 0.85], [257.4, 50.0, 242.1, 0.96],
    [267.4, 49.9, 248.6, 0.66], [257.0, 50.0, 258.6, 0.73], [249.8, 50.2, 265.0, 0.79],
    [236.2, 53.0, 264.5, 1.12], [225.1, 53.0, 257.4, 0.76], [213.8, 53.0, 265.3, 1.0],
    [201.8, 53.0, 253.0, 0.86], [194.6, 53.0, 263.3, 0.96],
  ];
  let seed = 12635;
  const random = () => {
    seed = (Math.imul(seed,1664525)+1013904223) >>> 0;
    return seed / 4294967296;
  };
  const form = new THREE.Object3D();
  function instance(x, y, z, sx, sy, sz, color, lean = 0) {
    form.position.set(x, y, z);
    form.rotation.set(lean, random()*Math.PI*2, 0, 'YXZ');
    form.scale.set(sx, sy, sz);
    form.updateMatrix();
    return { matrix: form.matrix.clone(), color: new THREE.Color(color) };
  }

  const stalks = [], caps = [], reeds = [], pads = [], lights = [];
  const stem = tintedGeometry(new THREE.CylinderGeometry(0.075, 0.13, 1, 7, 1).translate(0, 0.5, 0), (position, i) => {
    return new THREE.Color(0x233f37).lerp(new THREE.Color(0x55866a), position.getY(i));
  });
  const capProfile = [
    [0, -0.09], [0.34, -0.08], [0.65, -0.05], [0.84, 0.02], [0.71, 0.19],
    [0.49, 0.31], [0.23, 0.35], [0, 0.36],
  ];
  const cap = tintedGeometry(new THREE.LatheGeometry(capProfile.map(([r, y]) => new THREE.Vector2(r, y)), 23), (position, i) => {
    const y = position.getY(i);
    const angle = Math.atan2(position.getZ(i), position.getX(i));
    const radial = Math.hypot(position.getX(i),position.getZ(i));
    if (y > 0.15) return new THREE.Color(0x6c8f88).lerp(new THREE.Color(0xe1fff1), 0.23+0.27*Math.cos(angle*7+radial*6));
    const gill = 0.58 + 0.42*Math.pow(Math.cos(angle*9),2);
    return new THREE.Color(0xffffff).multiplyScalar(gill);
  });
  const blade = tintedGeometry(new THREE.PlaneGeometry(1, 1, 1, 5).translate(0, 0.5, 0), (position, i) => {
    const tip = position.getY(i);
    position.setX(i, position.getX(i)*(1-tip*0.99) + tip*tip*1.7);
    position.setZ(i, tip*tip*0.22);
    return new THREE.Color(0x132c29).lerp(new THREE.Color(0x79af76), tip*tip);
  });
  const pad = tintedGeometry(new THREE.CircleGeometry(1, 21, 0.25, Math.PI*2-0.47).rotateX(-Math.PI/2), (position, i) => {
    if (i === 0) return new THREE.Color(0x699f5d);
    position.setZ(i, position.getZ(i)*0.81);
    const tint = i%3 === 0 ? 0x497b49 : (i%2 === 0 ? 0x315844 : 0x3b6546);
    return new THREE.Color(tint);
  });

  colonies.forEach(([x,y,z,scale], index) => {
    const color = [0x8affd3, 0x69edc1, 0x8d9eff, 0xd6ff8c][index%4];
    for (let i = 0; i < 5; i++) {
      const angle = random()*Math.PI*2, spread = i === 0 ? 0 : 0.27 + random()*0.90;
      const px = x+Math.cos(angle)*spread, pz = z+Math.sin(angle)*spread;
      const size = scale*(i === 0 ? 0.86 : 0.24+random()*0.39);
      const tall = size*(0.70+random()*0.56);
      const top = y+tall;
      stalks.push(instance(px,y,pz,size,tall,size,0xffffff));
      caps.push(instance(px,top,pz,size,size*0.75,size,color,(random()-0.5)*0.39));
      if (i < 3) lights.push({ position: new THREE.Vector3(px,top+size*0.03,pz), color: new THREE.Color(color), size: size*4.1, opacity: 0.66 });
    }
    for (let i = 0; i < 13; i++) {
      reeds.push(instance(x+(random()-0.5)*3.2, y-0.02, z+(random()-0.5)*2.0,
        0.09+random()*0.18, 0.36+random()*0.99, 0.46, i%3 === 0 ? 0x879a76 : 0xc6e2b6,
        (random()-0.5)*0.28));
    }
  });

  for (const { center, side, width } of samples) {
    if (width < 3 || random() < 0.45) continue;
    const offset = (0.25+random()*0.53) * width * (random() < 0.5 ? -1 : 1);
    const x = center.x+side.y*offset, z = center.y-side.x*offset;
    const surface = x > 246 ? lowerWater : upperWater;
    const size = 0.21+random()*0.48;
    pads.push(instance(x,surface+0.018,z,size,1,size,random()<0.20 ? 0xbed790 : 0x9ad1ac));
    lights.push({
      position: new THREE.Vector3(x+(random()-0.5)*3.3,surface+0.4+random()*3.8,z+(random()-0.5)*2.5),
      color: new THREE.Color(random()<0.18 ? 0xb8adff : 0xacf688),
      size: 0.11+random()*0.30, opacity: 0.33+random()*0.36, drift: 0.15+random()*0.62,
    });
  }
  addInstances(group, stem, stalks, true);
  addInstances(group, cap, caps, true);
  addInstances(group, blade, reeds, true);
  addInstances(group, pad, pads, true);
  group.add(softLights(lights,time,height));
}

export function addSwampTunnel(map) {
  const time = { value: 0 };
  const height = { value: 720 };
  const tunnel = new THREE.Group();
  tunnel.name = 'Swamp tunnel';
  map.updateMatrixWorld(true);
  const glows = paintCave(map,time);
  const shafts = new THREE.Group();
  const growth = new THREE.Group();
  shafts.name = 'Swamp bulb halos';
  growth.name = 'Swamp bank growth';
  const water = waterMaterial(time);
  const mist = mistMaterial(time);
  const pools = [[lowerChannel,lowerWater], [chamberPool,upperWater]];
  const samples = [];
  for (const [stations, surface] of pools) {
    const channel = channelGeometry(stations,surface);
    const pool = new THREE.Mesh(channel.geometry,water);
    pool.renderOrder = 1;
    tunnel.add(pool);
    samples.push(...channel.samples.filter((_, i) => i%2 === 0));
    const haze = new THREE.Mesh(channelGeometry(stations,surface+0.64,1.13).geometry,mist);
    haze.renderOrder = 2;
    tunnel.add(haze);
  }
  if (glows.length) shafts.add(softLights(glows,time,height));
  dressBanks(growth,samples,time,height);

  // Build in world coordinates, then preserve the position under each layer's transform.
  (map.getObjectByName('Terrain') ?? map).attach(tunnel);
  (map.getObjectByName('Ties') ?? map).attach(shafts);
  (map.getObjectByName('Shrubs') ?? map).attach(growth);
  return {
    animate(position, seconds, screenHeight) {
      time.value = seconds;
      height.value = screenHeight;
      return viewingBounds.containsPoint(position);
    },
  };
}
