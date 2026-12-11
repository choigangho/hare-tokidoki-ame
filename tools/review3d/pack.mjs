// 검수 3D 페이지용 glb 압축: 텍스처 좌표 빼고(페이지는 월드 좌표 무늬) 위치·법선 양자화 + meshopt.
// node pack.mjs 입력.glb 출력.glb
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { dedup, prune, quantize, meshopt, weld, reorder, flatten, join } from '@gltf-transform/functions';
import { MeshoptEncoder, MeshoptDecoder } from 'meshoptimizer';
await MeshoptEncoder.ready; await MeshoptDecoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.encoder': MeshoptEncoder, 'meshopt.decoder': MeshoptDecoder });
const [src, dst] = process.argv.slice(2);
const doc = await io.read(src);
for (const m of doc.getRoot().listMeshes()) for (const p of m.listPrimitives()) {
  for (const s of p.listSemantics()) if (s.startsWith('TEXCOORD') || s.startsWith('TANGENT')) p.setAttribute(s, null);
}
await doc.transform(prune(), dedup(), flatten(), join({ keepNamed: false }), weld(), reorder({ encoder: MeshoptEncoder }),
  quantize({ quantizePosition: 16, quantizeNormal: 8, quantizeColor: 8 }),
  meshopt({ encoder: MeshoptEncoder, level: 'high' }));
await io.write(dst, doc);
