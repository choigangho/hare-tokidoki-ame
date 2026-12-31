"""cut.py 가 부른다: 장 폴더를 블렌더로 영상 하나로. blender -b --python cut_blend.py -- 장폴더 장수 가로 세로 나올.mp4"""
import bpy, os, sys

src, n, w, h, out = sys.argv[sys.argv.index("--") + 1:]; n, w, h = int(n), int(w), int(h)
s = bpy.context.scene; r = s.render
r.resolution_x, r.resolution_y, r.resolution_percentage = w, h, 100
r.fps, r.fps_base = 30, 1.0; s.frame_start, s.frame_end = 1, n
s.view_settings.view_transform = "Standard"; s.view_settings.look = "None"      # 색을 바꾸지 않는다
ed = s.sequence_editor_create(); strips = ed.strips if hasattr(ed, "strips") else ed.sequences      # 4.4 부터 strips
st = strips.new_image("cut", os.path.join(src, "0000.png"), 1, 1)
for i in range(1, n): st.elements.append(f"{i:04d}.png")
try: st.frame_final_duration = n
except AttributeError: st.duration = n      # 이름이 바뀐 판
r.use_sequencer = True; r.use_compositing = False
if hasattr(r.image_settings, "media_type"): r.image_settings.media_type = "VIDEO"      # 5.0 부터
r.image_settings.file_format = "FFMPEG"
f = r.ffmpeg; f.format = "MPEG4"; f.codec = "H264"; f.constant_rate_factor = "NONE"; f.video_bitrate, f.maxrate, f.minrate, f.buffersize = 40000, 60000, 0, 12000; f.ffmpeg_preset = "GOOD"; f.gopsize = 30; f.audio_codec = "NONE"
r.filepath = out; r.use_file_extension = False
bpy.ops.render.render(animation=True)
if not os.path.exists(out): raise SystemExit("영상이 나오지 않았어요")
