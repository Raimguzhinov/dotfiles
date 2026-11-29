# Проверка llama.cpp на Dell XPS 13 Plus 9320

## Что измерено

Dell с i7-1280P, Iris Xe и 32 ГБ RAM. Проверяли Gemma 3 4B Abliterated Q4_K_M через локальный `/v1/chat/completions` с одной последовательностью, 8192 токенами контекста, Vulkan offload всех слоёв, Flash Attention и Q8 KV. Источники замеров: `timings` API и `journalctl -b -u llama-cpp`. Первый запрос включал ожидание загрузки модели, поэтому его задержка не считается тёплым стартом.

| Запрос | Токены входа | Prefill | Генерация | До первого текста |
| --- | ---: | ---: | ---: | ---: |
| Короткий | 22 | 4,99 токена/с | 3,52 токена/с | 106,73 с |
| Длинный | 1989 | 38,82 токена/с, 51,24 с | 3,08 токена/с | 87,25 с |

На повторном запросе сервер вернул HTTP 500. `journalctl -k -b` зафиксировал `i915 GPU HANG` и сброс контекста одновременно с `ErrorDeviceLost` в журнале сервиса. Стек проходит через сохранение prompt cache, но не доказывает, что причина в кэше или Flash Attention. Измеренный `MemoryPeak` сервиса составил 7,17 ГиБ. Это измерение cgroup, а не размер весов или гарантия отсутствия свопа. Результат: текущая конфигурация не достигает 5 токенов/с и нестабильна.

## Какие настройки подходят

- Сервер стартует при загрузке системы. `load-on-startup=false` оставляет веса выгруженными до обращения. `GET /models` проверяет состояние без загрузки, `--models-max 1` ограничивает число одновременно загруженных моделей, а не время их жизни. `dedup-cache-models` скрывает дубли, не удаляет файлы. Это подтверждено локальным `/models` и [документацией роутера](https://github.com/ggml-org/llama.cpp/blob/b1b770d/tools/server/README.md).
- `hf-file` выбирает веса, проектор выбирается отдельно. Журнал показывает загрузку F16 `mmproj`, а `/models` после загрузки показывает вход `image`. Ответ на изображение не проверен. Веса и проектор занимают 2,49 и 0,85 ГБ на диске соответственно. [Исходник загрузчика](https://github.com/ggml-org/llama.cpp/blob/b1b770d/common/download.cpp#L806-L872), [файлы Hugging Face](https://huggingface.co/api/models/bartowski/mlabonne_gemma-3-4b-it-abliterated-GGUF/tree/main), [карточка модели](https://huggingface.co/mlabonne/gemma-3-4b-it-abliterated).
- `--parallel 1` подходит для одиночного чата. Контекст 8192 укладывается в замеренную конфигурацию, но для длинных разговоров не проверен. `--cache-ram 2048` ограничивает снимки промптов, не живой KV и не веса. `--threads-batch 20` задаёт потоки CPU, а не параллелизм GPU. Не доказано, что 8/20 потоков, Q8 KV и принудительный Flash Attention оптимальны. Глобальные флаги CLI имеют приоритет над пресетом. [Роутер](https://github.com/ggml-org/llama.cpp/blob/b1b770d/tools/server/README.md), [llama-bench](https://github.com/ggml-org/llama.cpp/blob/b1b770d/tools/llama-bench/README.md), [спецификация Intel](https://www.intel.com/content/www/us/en/products/sku/132224/intel-core-i71280p-processor-24m-cache-up-to-4-80-ghz/specifications.html).
- `CPUWeight=20`, `IOWeight=20` и `Nice=10` дают запас интерактивным задачам при конкуренции, но не регулируют приоритет GPU. `MemoryHigh=10G` создаёт давление reclaim, а не жёсткий лимит. `OOMScoreAdjust=500` повышает вероятность выбора сервиса при OOM. Эти настройки оставляем до проверки `memory.events` и давления памяти. [systemd resource control](https://www.freedesktop.org/software/systemd/man/latest/systemd.resource-control.html), [systemd.exec](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html).
- Журнал сообщает, что Mesa не может создать `//.cache` и отключает shader cache. `MESA_SHADER_CACHE_DIR` в доступном для записи каталоге сервиса имеет смысл проверить отдельно для холодного запуска. Не доказано, что это исправит зависание или ускорит генерацию. [Mesa](https://docs.mesa3d.org/envvars.html#envvar-MESA_SHADER_CACHE_DIR).

## Следующий замер

Не повторять полный Vulkan offload на рабочем столе после зафиксированного зависания. Сначала проверить ту же модель и версию llama.cpp на CPU: `--n-gpu-layers 0 --no-mmproj-offload`. Сравнить 6 и 8 потоков генерации, затем 8, 14 и 20 потоков prefill. Повторить одинаковые запросы без prompt reuse, отдельно измерить прогретую задержку первого токена и проверить синтетический PNG. Менять один параметр за раз: сначала CPU/Vulkan, потом F16 против Q8 при одинаковом Flash Attention, затем Flash Attention с F16. Если нужна проверка prompt cache, выключать его отдельно. [Документация бенчмарка](https://github.com/ggml-org/llama.cpp/blob/b1b770d/tools/llama-bench/README.md).

Context7 и Hugging Face ответили. gh_grep вернул HTTP 429 и 504, поэтому детали сверили с исходниками из Nix store. Конфигурация и версия llama.cpp не менялись.
