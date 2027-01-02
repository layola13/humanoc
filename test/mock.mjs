// Node mock: fake PlayCanvas + real host registration + real logic.mjs.
globalThis.document = { createElement: () => ({}), body: { append() {} } };
globalThis.addEventListener = () => {};
globalThis.innerWidth = 1280; globalThis.innerHeight = 720;
globalThis.fetch = async () => ({ json: async () => ({ LTC_MAT_1: {}, LTC_MAT_2: {} }) });
class Color { set() {} }
class Mat { constructor() { this.diffuse = new Color(); this.emissive = new Color(); this.specular = new Color(); this.ambient = new Color(); } update() {} }
class Ent {
  constructor() { this.children = []; }
  addChild(c) { this.children.push(c); }
  addComponent(type, opts) { this[type] = type === 'render' ? { material: opts?.material, meshInstances: [{ setInstancing() {} }] }
    : type === 'light' ? { color: new Color() }
    : type === 'camera' ? { clearColor: new Color() } : {}; }
  setLocalPosition() {} setLocalEulerAngles() {} setLocalScale() {} rotate() {} lookAt() {}
  findByName() { return new Ent(); }
}
class App {
  constructor() { this.root = new Ent(); this.scene = { lighting: {}, fog: { color: new Color() }, ambientLight: new Color() }; this.assets = { add() {}, load() {}, loadFromUrl() {} }; this.handlers = {}; }
  setCanvasFillMode() {} setCanvasResolution() {} setAreaLightLuts() {}
  on(ev, fn) { this.handlers[ev] = fn; } start() {}
}
const pc = {
  Entity: Ent, Application: App, StandardMaterial: Mat, Color,
  WasmModule: { setConfig() {} },
  FILLMODE_FILL_WINDOW: 0, RESOLUTION_AUTO: 0,
  LIGHTFALLOFF_INVERSESQUARED: 1, LIGHTSHAPE_RECT: 2,
  CameraFrame: class { constructor() { this.rendering = {}; this.bloom = {}; this.vignette = {}; this.volumetricFog = { tint: new Color() }; this.ssao = {}; this.dof = {}; this.taa = {}; this.colorLUT = {}; } update() {} },
  Asset: class { constructor() {} ready() {} on() {} },
  Geometry: class {}, Mesh: class { static fromGeometry() { return {}; } },
  MeshInstance: class { constructor() { this.material = new Mat(); } },
  Vec3: class { constructor(x, y, z) { this.x = x; this.y = y; this.z = z; } },
  Mat4: class { constructor() { this.data = new Float32Array(16); } setTRS() {} },
  Quat: class { setFromEulerAngles() { return this; } },
  VertexBuffer: class { constructor() {} },
  VertexFormat: { getDefaultInstancingFormat: () => ({}) },
  Curve: class { constructor() {} }, CurveSet: class { constructor() {} },
};
const arg = process.argv[2] || 'welcome';
const logic = await import('../examples/' + (arg.includes('/') ? arg : 'demos/' + arg) + '/logic.mjs');
const { run } = await import('../host/pc_host.mjs');
const app = run(pc, logic);
for (let i = 0; i < 120; i++) app.handlers.update(1 / 60);
console.log('MOCK_OK init+120 ticks, root children=' + app.root.children.length);
