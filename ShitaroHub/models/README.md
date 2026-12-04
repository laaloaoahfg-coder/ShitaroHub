# models/

3D-модели.

- `angel_v2.pack` : модель «Ангел» для вкладки skins (меши Roblox, текстуры и превью в одном файле).
  Если модель обновить, называй новый файл `angel_v3.pack` и поменяй `PACK_PATH` / `PACK_NAME` в
  `modules/skins.lua`: так инжектор не возьмёт старую копию из кэша.
- `manifest.lua` и `core/models.lua` : общий помощник для моделей по ID ассета или файлу `.rbxm`.
  Вкладка skins им не пользуется, это заготовка на будущее.

Пересобрать `.pack` из `.glb`:
`python3 tools/build_angel_pack.py angel.glb front.png models/angel_v2.pack` (нужны numpy и Pillow).

- `rubber_model_v2.glb` — исходная модель предмета; `rubber_item_v1.mesh` — упрощённая версия для Roblox, создаётся `tools/build_item_mesh.py` (numpy и fast-simplification).
- `rubber_item_preview_v1.png` — изображение на карточке скина предмета; загружается отдельно от модели.
