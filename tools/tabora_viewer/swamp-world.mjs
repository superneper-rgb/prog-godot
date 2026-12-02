import * as THREE from 'three';
import { makeHabitat } from './swamp-layout.mjs';
import { dressMarsh } from './swamp-growth.mjs';
import { addSwampTunnel, noiseGLSL, softLights } from './swamp-tunnel.mjs';

const fogGLSL = /* glsl */ `
  vec3 marshFog(vec3 rgb, vec3 point) {
    vec3 ray = point-cameraPosition;
    float distanceToEye = length(ray);
    float shelf = mix(54.0,168.0,smoothstep(85.0,150.0,point.y));
    float lowPoint = min(cameraPosition.y,point.y) + abs(ray.y)*0.28;
    float lowMist = exp(-max(0.0,lowPoint-shelf-2.0)*0.047);
    float grazing = 1.0-smoothstep(0.07,0.61,abs(ray.y)/max(distanceToEye,1.0));
    float thickness = 0.00037+0.0069*lowMist*grazing;
    float haze = 1.0-exp(-distanceToEye*thickness);
    vec3 air = mix(vec3(0.052,0.072,0.114),vec3(0.044,0.115,0.111),lowMist*0.75);
    return mix(rgb,air,haze*0.91);
  }
`;

const spillGLSL = /* glsl */ `
  uniform sampler2D marshLights;
  uniform vec4 marshLightRect;
  uniform vec2 marshLightElevation;
  vec3 marshSpill(vec3 point) {
    vec2 uv = (point.xz-marshLightRect.xy)*marshLightRect.zw;
    vec4 light = texture2D(marshLights,clamp(uv,0.0,1.0));
    float height = marshLightElevation.x + light.a*marshLightElevation.y;
    float vertical = 1.0-smoothstep(2.0,19.0,abs(point.y-height));
    return light.rgb*vertical;
  }
`;

function glowAtlas(bounds, lamps) {
  const resolution = 256;
  const width = bounds.max.x - bounds.min.x + 12;
  const depth = bounds.max.z - bounds.min.z + 12;
  const height = bounds.max.y - bounds.min.y + 72;
  const base = bounds.min.y - 4;
  const minX = bounds.min.x - 6;
  const minZ = bounds.min.z - 6;
  const scaleX = (resolution - 1) / width;
  const scaleZ = (resolution - 1) / depth;
  const colorField = new Float32Array(resolution * resolution * 4);
  const strongest = new Float32Array(resolution * resolution);
  for (const lamp of lamps) {
    const cx = (lamp.x - minX) * scaleX;
    const cz = (lamp.z - minZ) * scaleZ;
    const limitX = lamp.radius * scaleX;
    const limitZ = lamp.radius * scaleZ;
    for (let z = Math.max(0, Math.ceil(cz - limitZ)); z <= Math.min(resolution - 1, Math.floor(cz + limitZ)); z++) {
      for (let x = Math.max(0, Math.ceil(cx - limitX)); x <= Math.min(resolution - 1, Math.floor(cx + limitX)); x++) {
        const distance = Math.hypot((x - cx) / limitX, (z - cz) / limitZ);
        if (distance >= 1) continue;
        const effect = lamp.power * (1 - distance) ** 2.3;
        const cell = z * resolution + x;
        const row = cell * 4;
        colorField[row] += lamp.color.r * effect;
        colorField[row + 1] += lamp.color.g * effect;
        colorField[row + 2] += lamp.color.b * effect;
        if (effect > strongest[cell]) {
          strongest[cell] = effect;
          colorField[row + 3] = (lamp.y - base) / height;
        }
      }
    }
  }
  const pixels = Uint8Array.from(colorField, value => Math.round(255 * Math.min(1, Math.max(0, value))));
  const texture = new THREE.DataTexture(pixels, resolution, resolution, THREE.RGBAFormat);
  texture.minFilter = THREE.LinearFilter;
  texture.magFilter = THREE.LinearFilter;
  texture.needsUpdate = true;
  return {
    marshLights: { value: texture },
    marshLightRect: { value: new THREE.Vector4(minX, minZ, 1 / width, 1 / depth) },
    marshLightElevation: { value: new THREE.Vector2(base, height) },
  };
}

function grade(material, style, lights) {
  const cave = material.userData.swampTunnelGrade === true;
  const generated = style === 'growth' || style === 'wood' || style === 'canopy';
  const previous = material.onBeforeCompile;
  const key = material.customProgramCacheKey();
  material.customProgramCacheKey = () => `marsh:${style}:${cave ? key : 'exterior'}`;
  material.onBeforeCompile = (shader, renderer) => {
    previous.call(material, shader, renderer);
    Object.assign(shader.uniforms, lights);
    shader.vertexShader = 'varying vec3 marshWorld;\n' + shader.vertexShader.replace('#include <project_vertex>', /* glsl */ `
      #include <project_vertex>
      vec4 marshPosition = vec4(transformed,1.0);
      #ifdef USE_INSTANCING
        marshPosition = instanceMatrix*marshPosition;
      #endif
      marshWorld = (modelMatrix*marshPosition).xyz;
    `);
    shader.fragmentShader = /* glsl */ `
      varying vec3 marshWorld;
      ${cave ? '' : noiseGLSL}
      ${fogGLSL}
      ${spillGLSL}
    ` + shader.fragmentShader.replace('#include <opaque_fragment>', /* glsl */ `
      vec3 rgb = outgoingLight;
      ${generated ? '' : /* glsl */ `
        vec2 p = marshWorld.xz;
        float original = max(dot(rgb,vec3(0.23,0.68,0.09)),0.0);
        float value = sqrt(min(original,2.6));
        vec3 worldNormal = normalize(cross(dFdx(marshWorld),dFdy(marshWorld)));
        worldNormal *= worldNormal.y < 0.0 ? -1.0 : 1.0;
        float top = smoothstep(0.22,0.96,worldNormal.y);
        float moonlit = max(0.0,dot(worldNormal,normalize(vec3(-0.46,0.76,-0.48))));
        float mottled = swampCloud(p*0.037 + marshWorld.y*0.021);
        float detail = swampNoise(p*0.41 + marshWorld.y*0.11);
        float grove = swampNoise(p*0.011+5.1);
        vec3 stone = mix(vec3(0.052,0.069,0.103),vec3(0.097,0.071,0.116),grove);
        vec3 moss = mix(vec3(0.030,0.090,0.067),vec3(0.079,0.122,0.051),grove);
        vec3 earth = mix(stone,moss,smoothstep(0.24,0.82,mottled)*top);
        rgb = earth*(0.21+0.88*value)*(0.62+0.51*moonlit)*(0.77+0.46*detail);
        rgb += vec3(0.007,0.011,0.016) + min(outgoingLight,vec3(1.1))*vec3(0.024,0.033,0.037);
        float mossFlecks = smoothstep(0.53,0.85,detail)*top*mottled;
        rgb += vec3(0.012,0.061,0.033)*mossFlecks;
        ${style === 'stone' || style === 'bulb' ? /* glsl */ `
          rgb = mix(rgb,vec3(0.083,0.089,0.107)*(0.23+value),0.28);
        ` : ''}
        ${style === 'shrubs' ? /* glsl */ `
          rgb = mix(rgb,vec3(0.043,0.139,0.086)*(0.41+value),0.53);
        ` : ''}
        ${style === 'bulb' ? /* glsl */ `
          #ifdef USE_MAP
            float bright = smoothstep(0.28,0.77,sampledDiffuseColor.r);
            bright *= smoothstep(0.13,0.50,sampledDiffuseColor.r-sampledDiffuseColor.b);
            rgb = mix(rgb,mix(vec3(0.052,0.35,0.29),vec3(0.46,0.96,0.74),bright),bright*0.83);
          #endif
        ` : ''}
      `}
      ${style === 'wood' ? /* glsl */ `
        vec2 bark = marshWorld.xz + vec2(0.17,-0.23)*marshWorld.y;
        float fibers = swampNoise(bark*1.85 + 0.6*swampNoise(bark*0.34));
        float lichens = swampCloud(marshWorld.xz*0.41 + marshWorld.y*0.87);
        rgb *= 0.60+0.62*fibers;
        rgb += vec3(0.008,0.041,0.032)*smoothstep(0.53,0.86,lichens);
      ` : ''}
      ${style === 'canopy' ? /* glsl */ `
        float leaves = swampCloud(marshWorld.xz*0.76 + vec2(0.58,0.39)*marshWorld.y);
        rgb *= 0.67+0.58*leaves;
        rgb += vec3(0.004,0.024,0.022)*smoothstep(0.56,0.86,leaves);
      ` : ''}
      rgb += marshSpill(marshWorld)*${generated ? '0.20' : '0.58'};
      rgb = marshFog(rgb,marshWorld);
      outgoingLight = ${cave ? 'mix(rgb,outgoingLight,swampFootprint(marshWorld))' : 'rgb'};
      #include <opaque_fragment>
    `);
  };
}

function paintTerrain(map, lights) {
  const painted = new Set();
  map.traverse(mesh => {
    if (!mesh.isMesh) return;
    for (const material of [].concat(mesh.material)) {
      if (!material?.isMeshBasicMaterial || painted.has(material)) continue;
      const name = material.name;
      if (!/^(terrain|tie|shrub)_/.test(name)) continue;
      painted.add(material);
      const isBulb = name === 'tie_0059' || name === 'tie_0060';
      const style = isBulb ? 'bulb' : name.startsWith('tie_') ? 'stone' : name.startsWith('shrub_') ? 'shrubs' : 'ground';
      grade(material, style, lights);
    }
  });
}

const worldVertex = /* glsl */ `
  varying vec3 marshWorld;
  varying float depthBelow;
  attribute float waterDepth;
  void main() {
    marshWorld = (modelMatrix*vec4(position,1.0)).xyz;
    depthBelow = waterDepth;
    gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.0);
  }
`;

function poolMaterial(time, lights) {
  return new THREE.ShaderMaterial({
    uniforms: { ...lights, marshTime: time },
    vertexShader: worldVertex,
    fragmentShader: /* glsl */ `
      varying vec3 marshWorld;
      varying float depthBelow;
      uniform float marshTime;
      ${noiseGLSL}
      ${fogGLSL}
      ${spillGLSL}
      void main() {
        vec2 p = marshWorld.xz;
        vec3 eye = normalize(cameraPosition-marshWorld);
        float fine = swampNoise(p*0.68+vec2(marshTime*0.22,-marshTime*0.14));
        float waterDepth = depthBelow + (fine-0.58)*0.46;
        if (waterDepth < 0.04) discard;
        float shallows = 1.0-smoothstep(0.12,3.85,waterDepth);
        float tannin = swampCloud(p*0.103+vec2(marshTime*0.018,0));
        vec3 water = mix(vec3(0.008,0.056,0.074),vec3(0.021,0.114,0.111),tannin);
        water = mix(water,vec3(0.050,0.131,0.085),shallows*0.82);
        float warp = swampCloud(p*0.33-vec2(marshTime*0.031,0.0));
        float rippleA = sin(p.x*1.05+p.y*1.22+12.0*warp-marshTime*1.10);
        float rippleB = sin(p.x*0.51-p.y*1.04+13.8*tannin+marshTime*0.62);
        vec3 normal = normalize(vec3(0.022*rippleA,1.0,0.037*rippleB));
        float reflection = pow(1.0-max(0.0,dot(eye,normal)),3.3);
        vec3 skyReflection = mix(vec3(0.066,0.124,0.143),vec3(0.118,0.147,0.198),tannin);
        water = mix(water,skyReflection,reflection*(0.55+0.12*warp));
        vec3 moon = normalize(vec3(-0.61,0.19,-0.76));
        float glint = pow(max(0.0,dot(reflect(-eye,normal),moon)),63.0);
        float breaks = smoothstep(0.40,0.80,warp*0.70+fine*0.30);
        water += vec3(0.26,0.40,0.46)*glint*(0.06+0.34*breaks)*(0.77+0.23*rippleB);
        float shore = (1.0-smoothstep(0.12,0.58,waterDepth))*smoothstep(0.25,0.80,fine);
        water += vec3(0.091,0.16,0.08)*shore;
        float duckweed = shallows*smoothstep(0.66,0.85,tannin+0.12*fine);
        water = mix(water,vec3(0.091,0.166,0.064),duckweed*0.55);
        vec3 bokehSample = marshWorld + vec3(rippleA*2.5,0.9,rippleB*1.6);
        water += marshSpill(bokehSample)*(0.70+0.40*rippleB);
        gl_FragColor = vec4(marshFog(water,marshWorld),1.0);
        #include <colorspace_fragment>
      }
    `,
  });
}

function addMist(group, pools, time) {
  const geometry = new THREE.PlaneGeometry(2, 2).rotateX(-Math.PI / 2);
  const material = new THREE.ShaderMaterial({
    uniforms: { marshTime: time },
    transparent: true,
    depthWrite: false,
    side: THREE.DoubleSide,
    vertexShader: /* glsl */ `
      varying vec3 marshWorld;
      varying vec2 mistUv;
      void main() {
        marshWorld = (modelMatrix*vec4(position,1.0)).xyz;
        mistUv = uv*2.0-1.0;
        gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.0);
      }
    `,
    fragmentShader: /* glsl */ `
      varying vec3 marshWorld;
      varying vec2 mistUv;
      uniform float marshTime;
      ${noiseGLSL}
      void main() {
        float margin = 1.0-smoothstep(0.18,0.98,length(mistUv));
        vec2 p = marshWorld.xz*vec2(0.077,0.035);
        p += vec2(marshTime*0.22,-marshTime*0.071);
        float bands = smoothstep(0.39,0.81,swampCloud(p + 0.3*sin(p.yx*1.8)));
        float distanceToEye = length(marshWorld-cameraPosition);
        float opacity = margin*bands*smoothstep(4.0,28.0,distanceToEye)*0.31;
        gl_FragColor = vec4(0.081,0.216,0.20,opacity);
        #include <colorspace_fragment>
      }
    `,
  });
  for (const { site, surface } of pools) {
    for (let sheet = 0; sheet < 2; sheet++) {
      const fog = new THREE.Mesh(geometry, material);
      fog.position.set(site.x + sheet * 4, surface + 1.4 + sheet * 3.1, site.z - sheet * 9);
      fog.scale.set(site.width * (0.95 - sheet * 0.18), 1, site.depth * (0.84 - sheet * 0.22));
      fog.rotation.y = sheet * 0.14;
      fog.renderOrder = 2;
      group.add(fog);
    }
  }
}

function marshSky(time) {
  const material = new THREE.ShaderMaterial({
    uniforms: { marshTime: time },
    depthWrite: false,
    depthTest: false,
    side: THREE.BackSide,
    vertexShader: /* glsl */ `
      varying vec3 skyDirection;
      void main() {
        skyDirection = position;
        vec4 clip = projectionMatrix*vec4(mat3(viewMatrix)*position,1.0);
        gl_Position = clip.xyww;
      }
    `,
    fragmentShader: /* glsl */ `
      varying vec3 skyDirection;
      uniform float marshTime;
      ${noiseGLSL}
      void main() {
        vec3 d = normalize(skyDirection);
        float elevation = d.y;
        float horizon = exp(-abs(elevation+0.027)*5.1);
        float indigo = smoothstep(-0.35,0.71,elevation);
        vec3 sky = mix(vec3(0.011,0.028,0.041),vec3(0.012,0.018,0.047),indigo);
        sky += vec3(0.032,0.073,0.089)*horizon;
        vec2 skyCell = vec2(atan(d.z,d.x),asin(elevation));
        float cloud = swampCloud(skyCell*vec2(3.7,12.0)+vec2(marshTime*0.008,0.0));
        float layers = swampCloud(skyCell*vec2(5.1,22.0) + 6.7*cloud);
        float vapor = smoothstep(0.34,0.78,cloud*0.6+layers*0.4)*(0.28+0.72*horizon);
        sky += mix(vec3(0.032,0.016,0.062),vec3(0.012,0.045,0.058),cloud)*vapor;
        vec2 dots = skyCell*vec2(236.0,133.0);
        float star = step(0.994,swampHash(floor(dots)));
        star *= 1.0-smoothstep(0.030,0.14,length(fract(dots)-0.5));
        sky += vec3(0.26,0.36,0.55)*star*smoothstep(0.07,0.55,elevation)*(1.0-vapor);
        vec3 moon = normalize(vec3(-0.61,0.19,-0.76));
        float angle = acos(clamp(dot(d,moon),-1.0,1.0));
        float halo = exp(-angle*10.5);
        float moonDisc = 1.0-smoothstep(0.022,0.024,angle);
        float craters = swampCloud(skyCell*167.0);
        sky += vec3(0.102,0.228,0.287)*halo*(1.0-0.44*vapor);
        sky += vec3(0.59,0.84,0.78)*moonDisc*(0.77+0.30*craters)*(1.0-0.54*vapor);
        gl_FragColor = vec4(sky,1.0);
        #include <colorspace_fragment>
      }
    `,
  });
  const mesh = new THREE.Mesh(new THREE.SphereGeometry(1, 32, 20), material);
  mesh.frustumCulled = false;
  mesh.renderOrder = -10;
  return mesh;
}

function shoreView(habitat) {
  const pool = habitat.pools.find(({ site }) => site.x === -215);
  const shore = habitat.sample(-170, -60);
  if (!pool || !shore) return null;
  return {
    eye: new THREE.Vector3(-170, Math.max(shore.height + 5.5, pool.surface + 6.55), -60),
    target: new THREE.Vector3(-242, pool.surface + 4.5, -149),
  };
}

export function addSwampWorld(map) {
  const time = { value: 0 };
  const viewHeight = { value: 720 };
  const terrain = map.getObjectByName('Terrain') ?? map;
  const shrubs = map.getObjectByName('Shrubs') ?? map;
  map.updateMatrixWorld(true);
  const habitat = makeHabitat(terrain, map.getObjectByName('Ties'));
  const tunnel = addSwampTunnel(map);

  const marshGrowth = new THREE.Group();
  marshGrowth.name = 'Cypresses and bioluminescent undergrowth';
  const growthMaterials = [];
  const { lights, spills } = dressMarsh(habitat, marshGrowth, (material, style) => growthMaterials.push({ material, style }));
  const atlas = glowAtlas(habitat.bounds, spills);
  growthMaterials.forEach(({ material, style }) => grade(material, style, atlas));
  paintTerrain(map, atlas);
  marshGrowth.add(softLights(lights, time, viewHeight, { falloff: 0.0023, maxSize: 112 }));
  shrubs.attach(marshGrowth);

  const marshWater = new THREE.Group();
  marshWater.name = 'Surface pools and drifting mist';
  if (habitat.pools.length) {
    const water = poolMaterial(time, atlas);
    habitat.pools.forEach(pool => marshWater.add(new THREE.Mesh(habitat.poolGeometry(pool), water)));
    addMist(marshWater, habitat.pools, time);
  }
  terrain.attach(marshWater);
  map.add(marshSky(time));

  const animatedBounds = habitat.bounds.clone().expandByVector(new THREE.Vector3(125, 138, 125));
  return {
    shore: shoreView(habitat),
    animate(position, seconds, screenHeight) {
      time.value = seconds;
      viewHeight.value = screenHeight;
      const nearTunnel = tunnel.animate(position, seconds, screenHeight);
      return nearTunnel || animatedBounds.containsPoint(position);
    },
    dispose() { atlas.marshLights.value.dispose(); },
  };
}
