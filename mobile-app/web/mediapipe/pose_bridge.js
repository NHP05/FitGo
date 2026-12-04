(function () {
  'use strict';

  const LOCAL_BUNDLE_URL = './vision_bundle.mjs';
  const LOCAL_WASM_DIR = './mediapipe/wasm';
  const LOCAL_MODEL_URL = './mediapipe/models/pose_landmarker_lite.task';

  const CDN_BUNDLE_URL =
    'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@1.3.0/vision_bundle.mjs';
  const CDN_WASM_DIR =
    'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@1.3.0/wasm';
  const CDN_MODEL_URL =
    'https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/latest/pose_landmarker_lite.task';

  const EMERALD = '#10B981';
  const ORANGE = '#F97316';
  const DARK_BG = '#020617';

  const POSE_CONNECTIONS = [
    [0, 1], [1, 2], [2, 3], [3, 7],
    [0, 4], [4, 5], [5, 6], [6, 8],
    [9, 10],
    [11, 12],
    [11, 13], [13, 15], [15, 17], [15, 19], [15, 21], [17, 19],
    [12, 14], [14, 16], [16, 18], [16, 20], [16, 22], [18, 20],
    [11, 23], [12, 24], [23, 24],
    [23, 25], [25, 27], [27, 29], [27, 31], [29, 31],
    [24, 26], [26, 28], [28, 30], [28, 32], [30, 32],
  ];

  const KEY_JOINTS = new Set([11, 12, 13, 14, 15, 16, 23, 24, 25, 26, 27, 28]);

  class FitGoPoseBridgeImpl {
    constructor() {
      this._container = null;
      this._video = null;
      this._canvas = null;
      this._ctx = null;
      this._resizeObserver = null;

      this._poseLandmarker = null;
      this._modelPromise = null;
      this._delegate = 'NONE';
      this._modelReady = false;

      this._sessionToken = 0;
      this._running = false;
      this._mode = 'idle'; // 'idle' | 'camera' | 'video'
      this._mirror = false;

      this._rafId = null;
      this._activeStream = null;
      this._activeObjectUrl = null;
      this._activeListeners = [];

      this._lastVideoTime = -1;
      this._lastFrameTs = 0;
      this._fps = 0;
      this._avgInferenceMs = 0;
      this._inferenceWindow = [];
      this._lastLandmarks = null;

      this._isFormCorrect = true;
      this._errorEdgeKeys = new Set();
      this._errorJoints = new Set();

      this._callbacks = null;
      this._audioCtx = null;
    }

    mount(container) {
      if (!container) return;
      if (this._container === container && this._canvas && this._video) {
        this._syncCanvasSize();
        return;
      }
      this._teardownDomOnly();

      this._container = container;
      this._container.style.position = 'relative';
      this._container.style.width = '100%';
      this._container.style.height = '100%';
      this._container.style.overflow = 'hidden';
      this._container.style.backgroundColor = DARK_BG;
      this._container.style.pointerEvents = 'none';

      const video = document.createElement('video');
      video.playsInline = true;
      video.muted = true;
      video.autoplay = true;
      video.style.position = 'absolute';
      video.style.width = '1px';
      video.style.height = '1px';
      video.style.opacity = '0';
      video.style.pointerEvents = 'none';

      const canvas = document.createElement('canvas');
      canvas.style.width = '100%';
      canvas.style.height = '100%';
      canvas.style.display = 'block';
      canvas.style.pointerEvents = 'none';

      this._container.appendChild(video);
      this._container.appendChild(canvas);

      this._video = video;
      this._canvas = canvas;
      this._ctx = canvas.getContext('2d', { alpha: false });

      this._syncCanvasSize();
      if (typeof ResizeObserver !== 'undefined') {
        this._resizeObserver = new ResizeObserver(() => this._syncCanvasSize());
        this._resizeObserver.observe(this._container);
      }
    }

    _syncCanvasSize() {
      if (!this._container || !this._canvas) return;
      const rect = this._container.getBoundingClientRect();
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      const w = Math.max(1, Math.round(rect.width * dpr));
      const h = Math.max(1, Math.round(rect.height * dpr));
      if (this._canvas.width !== w || this._canvas.height !== h) {
        this._canvas.width = w;
        this._canvas.height = h;
      }
    }

    async _ensureModelLoaded(callbacks) {
      if (this._poseLandmarker) {
        return this._poseLandmarker;
      }
      if (this._modelPromise) {
        return this._modelPromise;
      }

      this._modelPromise = (async () => {
        this._emitStatus(callbacks, 'loading_model', 'Đang nạp mô hình MediaPipe Pose (33 điểm khớp)...');

        let visionModule;
        try {
          visionModule = await import(LOCAL_BUNDLE_URL);
        } catch (localImportErr) {
          visionModule = await import(CDN_BUNDLE_URL);
        }

        const { FilesetResolver, PoseLandmarker } = visionModule;

        let filesetResolver;
        try {
          filesetResolver = await FilesetResolver.forVisionTasks(LOCAL_WASM_DIR);
        } catch (localWasmErr) {
          filesetResolver = await FilesetResolver.forVisionTasks(CDN_WASM_DIR);
        }

        const modelPath = await this._resolveModelPath();

        try {
          this._poseLandmarker = await PoseLandmarker.createFromOptions(filesetResolver, {
            baseOptions: {
              modelAssetPath: modelPath,
              delegate: 'GPU',
            },
            runningMode: 'VIDEO',
            numPoses: 1,
            minPoseDetectionConfidence: 0.5,
            minPosePresenceConfidence: 0.5,
            minTrackingConfidence: 0.5,
          });
          this._delegate = 'GPU';
        } catch (gpuErr) {
          this._poseLandmarker = await PoseLandmarker.createFromOptions(filesetResolver, {
            baseOptions: {
              modelAssetPath: modelPath,
              delegate: 'CPU',
            },
            runningMode: 'VIDEO',
            numPoses: 1,
            minPoseDetectionConfidence: 0.5,
            minPosePresenceConfidence: 0.5,
            minTrackingConfidence: 0.5,
          });
          this._delegate = 'CPU';
        }

        this._modelReady = true;
        return this._poseLandmarker;
      })();

      try {
        return await this._modelPromise;
      } catch (err) {
        this._modelPromise = null;
        throw err;
      }
    }

    async _resolveModelPath() {
      try {
        const res = await fetch(LOCAL_MODEL_URL, { method: 'HEAD' });
        if (res.ok) return LOCAL_MODEL_URL;
      } catch (_) {
        // Fallback to CDN only when local asset is missing
      }
      return CDN_MODEL_URL;
    }

    async startCamera(callbacks) {
      this.stop();
      const token = ++this._sessionToken;
      this._callbacks = callbacks || null;

      if (!this._video || !this._canvas) {
        this._emitError(callbacks, 'Không tìm thấy khung hiển thị Camera AI.');
        return;
      }

      if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
        this._emitError(
          callbacks,
          'Trình duyệt không hỗ trợ Camera. Bạn có thể chuyển sang Video Mẫu AI hoặc Mô phỏng.',
        );
        return;
      }

      try {
        this._emitStatus(callbacks, 'requesting_camera', 'Đang xin quyền truy cập Camera và nạp mô hình AI...');
        const [_, stream] = await Promise.all([
          this._ensureModelLoaded(callbacks),
          navigator.mediaDevices.getUserMedia({
            video: {
              facingMode: 'user',
              width: { ideal: 640 },
              height: { ideal: 480 },
            },
            audio: false,
          }),
        ]);

        if (token !== this._sessionToken) {
          stream.getTracks().forEach((t) => t.stop());
          return;
        }

        this._activeStream = stream;
        this._mode = 'camera';
        this._mirror = true;
        this._running = true;
        this._lastVideoTime = -1;
        this._lastLandmarks = null;
        this._inferenceWindow = [];

        this._video.srcObject = stream;
        this._video.loop = false;
        await this._video.play();

        if (token !== this._sessionToken) {
          this.stop();
          return;
        }

        this._emitStatus(
          callbacks,
          'running',
          `Camera AI đang hoạt động (${this._delegate})`,
        );
        this._startRafLoop(token);
      } catch (err) {
        if (token !== this._sessionToken) return;
        this.stop();
        const msg =
          err && err.name === 'NotAllowedError'
            ? 'Bạn đã từ chối quyền Camera. Hãy cấp quyền hoặc chuyển sang Video Mẫu AI.'
            : 'Không thể khởi động Camera AI. Bạn có thể dùng Video Mẫu AI hoặc Mô phỏng.';
        this._emitError(callbacks, msg);
      }
    }

    pickVideoFile(callbacks) {
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = 'video/mp4,video/webm,video/*';
      input.style.display = 'none';
      document.body.appendChild(input);

      const cleanupInput = () => {
        input.removeEventListener('change', onChange);
        input.removeEventListener('cancel', onCancel);
        if (input.parentNode) {
          input.parentNode.removeChild(input);
        }
      };

      const onCancel = () => {
        cleanupInput();
      };

      const onChange = () => {
        const file = input.files && input.files[0];
        cleanupInput();
        if (file) {
          this.startVideoFile(file, callbacks);
        }
      };

      input.addEventListener('change', onChange, { once: true });
      input.addEventListener('cancel', onCancel, { once: true });
      input.click();
    }

    async startVideoFile(file, callbacks) {
      this.stop();
      const token = ++this._sessionToken;
      this._callbacks = callbacks || null;

      if (!this._video || !this._canvas) {
        this._emitError(callbacks, 'Không tìm thấy khung hiển thị Video AI.');
        return;
      }

      try {
        this._emitStatus(callbacks, 'loading_video', 'Đang chuẩn bị Video Mẫu và mô hình MediaPipe Pose...');
        await this._ensureModelLoaded(callbacks);

        if (token !== this._sessionToken) return;

        const objectUrl = URL.createObjectURL(file);
        this._activeObjectUrl = objectUrl;
        this._mode = 'video';
        this._mirror = false;
        this._running = true;
        this._lastVideoTime = -1;
        this._lastLandmarks = null;
        this._inferenceWindow = [];

        this._video.srcObject = null;
        this._video.loop = true;
        this._video.muted = true;
        this._video.src = objectUrl;

        await new Promise((resolve, reject) => {
          const onLoaded = () => {
            this._removeVideoListener('loadeddata', onLoaded);
            this._removeVideoListener('error', onErr);
            resolve();
          };
          const onErr = () => {
            this._removeVideoListener('loadeddata', onLoaded);
            this._removeVideoListener('error', onErr);
            reject(new Error('Video format error'));
          };
          this._addVideoListener('loadeddata', onLoaded);
          this._addVideoListener('error', onErr);
        });

        if (token !== this._sessionToken) {
          this.stop();
          return;
        }

        await this._video.play();

        if (token !== this._sessionToken) {
          this.stop();
          return;
        }

        this._emitStatus(
          callbacks,
          'running',
          `Video Mẫu AI đang phân tích (${this._delegate})`,
        );
        this._startRafLoop(token);
      } catch (err) {
        if (token !== this._sessionToken) return;
        this.stop();
        this._emitError(
          callbacks,
          'Không thể đọc tệp video này. Vui lòng chọn định dạng .mp4 hoặc .webm hợp lệ.',
        );
      }
    }

    _addVideoListener(type, fn) {
      if (!this._video) return;
      this._video.addEventListener(type, fn);
      this._activeListeners.push({ target: this._video, type, fn });
    }

    _removeVideoListener(type, fn) {
      if (!this._video) return;
      this._video.removeEventListener(type, fn);
      this._activeListeners = this._activeListeners.filter(
        (item) => !(item.type === type && item.fn === fn),
      );
    }

    _startRafLoop(token) {
      const step = () => {
        if (token !== this._sessionToken || !this._running) {
          this._rafId = null;
          return;
        }

        this._processFrame();

        if (token === this._sessionToken && this._running) {
          this._rafId = window.requestAnimationFrame(step);
        } else {
          this._rafId = null;
        }
      };

      this._rafId = window.requestAnimationFrame(step);
    }

    _processFrame() {
      const video = this._video;
      const canvas = this._canvas;
      const ctx = this._ctx;
      if (!video || !canvas || !ctx || video.readyState < 2 || video.videoWidth === 0) {
        return;
      }

      const now = performance.now();
      if (this._poseLandmarker && video.currentTime !== this._lastVideoTime) {
        this._lastVideoTime = video.currentTime;
        const t0 = performance.now();
        const result = this._poseLandmarker.detectForVideo(video, now);
        const inferenceMs = Math.max(1, Math.round(performance.now() - t0));

        this._inferenceWindow.push(inferenceMs);
        if (this._inferenceWindow.length > 20) {
          this._inferenceWindow.shift();
        }
        const sumMs = this._inferenceWindow.reduce((a, b) => a + b, 0);
        this._avgInferenceMs = Math.round(sumMs / this._inferenceWindow.length);

        if (this._lastFrameTs > 0) {
          const dt = now - this._lastFrameTs;
          if (dt > 0) {
            const instFps = 1000 / dt;
            this._fps = this._fps === 0
              ? Math.round(instFps)
              : Math.round(this._fps * 0.75 + instFps * 0.25);
          }
        }
        this._lastFrameTs = now;

        const landmarks =
          result && result.landmarks && result.landmarks.length > 0
            ? result.landmarks[0]
            : null;
        this._lastLandmarks = landmarks;

        if (landmarks && this._callbacks && typeof this._callbacks.onLandmarks === 'function') {
          this._callbacks.onLandmarks(
            JSON.stringify({
              landmarks,
              timestampMs: Math.round(now),
              inferenceMs,
              fps: this._fps,
              avgInferenceMs: this._avgInferenceMs,
              delegate: this._delegate,
            }),
          );
        }
      }

      this._renderCanvasFrame(ctx, canvas, video, this._lastLandmarks);
    }

    _renderCanvasFrame(ctx, canvas, video, landmarks) {
      const cw = canvas.width;
      const ch = canvas.height;
      const vw = video.videoWidth || 640;
      const vh = video.videoHeight || 480;

      ctx.fillStyle = DARK_BG;
      ctx.fillRect(0, 0, cw, ch);

      const scale = Math.min(cw / vw, ch / vh);
      const drawW = vw * scale;
      const drawH = vh * scale;
      const offsetX = (cw - drawW) / 2;
      const offsetY = (ch - drawH) / 2;

      ctx.save();
      if (this._mirror) {
        ctx.translate(cw, 0);
        ctx.scale(-1, 1);
      }
      ctx.drawImage(video, offsetX, offsetY, drawW, drawH);

      if (landmarks && landmarks.length >= 33) {
        this._drawSkeleton(ctx, landmarks, offsetX, offsetY, drawW, drawH);
      }
      ctx.restore();
    }

    _drawSkeleton(ctx, landmarks, offsetX, offsetY, drawW, drawH) {
      const lineW = Math.max(2.5, Math.min(drawW, drawH) * 0.011);
      const jointR = Math.max(3.5, Math.min(drawW, drawH) * 0.015);

      ctx.lineCap = 'round';
      for (const [aIdx, bIdx] of POSE_CONNECTIONS) {
        const a = landmarks[aIdx];
        const b = landmarks[bIdx];
        if (!a || !b) continue;
        if ((a.visibility ?? 1) < 0.35 || (b.visibility ?? 1) < 0.35) continue;

        const key = aIdx < bIdx ? `${aIdx}-${bIdx}` : `${bIdx}-${aIdx}`;
        const isErr = this._errorEdgeKeys.has(key);

        ctx.beginPath();
        ctx.strokeStyle = isErr ? ORANGE : EMERALD;
        ctx.lineWidth = isErr ? lineW * 1.35 : lineW;
        ctx.moveTo(offsetX + a.x * drawW, offsetY + a.y * drawH);
        ctx.lineTo(offsetX + b.x * drawW, offsetY + b.y * drawH);
        ctx.stroke();
      }

      for (let i = 0; i < landmarks.length; i++) {
        if (!KEY_JOINTS.has(i)) continue;
        const lm = landmarks[i];
        if (!lm || (lm.visibility ?? 1) < 0.35) continue;

        const cx = offsetX + lm.x * drawW;
        const cy = offsetY + lm.y * drawH;
        const isErr = this._errorJoints.has(i);

        ctx.beginPath();
        ctx.fillStyle = isErr ? ORANGE : EMERALD;
        ctx.arc(cx, cy, jointR * 1.3, 0, Math.PI * 2);
        ctx.fill();

        ctx.beginPath();
        ctx.fillStyle = '#FFFFFF';
        ctx.arc(cx, cy, jointR * 0.55, 0, Math.PI * 2);
        ctx.fill();
      }
    }

    setOverlayFeedback(isFormCorrect, errorSegmentsJson) {
      this._isFormCorrect = Boolean(isFormCorrect);
      this._errorEdgeKeys.clear();
      this._errorJoints.clear();

      if (errorSegmentsJson) {
        try {
          const parsed =
            typeof errorSegmentsJson === 'string'
              ? JSON.parse(errorSegmentsJson)
              : errorSegmentsJson;
          if (Array.isArray(parsed)) {
            for (const pair of parsed) {
              if (Array.isArray(pair) && pair.length >= 2) {
                const a = Number(pair[0]);
                const b = Number(pair[1]);
                const key = a < b ? `${a}-${b}` : `${b}-${a}`;
                this._errorEdgeKeys.add(key);
                this._errorJoints.add(a);
                this._errorJoints.add(b);
              }
            }
          }
        } catch (_) {
          // Ignore malformed overlay payload
        }
      }
    }

    playRepBeep() {
      try {
        const AudioCtx = window.AudioContext || window.webkitAudioContext;
        if (!AudioCtx) return;
        if (!this._audioCtx || this._audioCtx.state === 'closed') {
          this._audioCtx = new AudioCtx();
        }
        if (this._audioCtx.state === 'suspended') {
          this._audioCtx.resume().catch(() => {});
        }
        const now = this._audioCtx.currentTime;
        const osc = this._audioCtx.createOscillator();
        const gain = this._audioCtx.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(880, now);
        gain.gain.setValueAtTime(0.08, now);
        gain.gain.exponentialRampToValueAtTime(0.001, now + 0.09);
        osc.connect(gain);
        gain.connect(this._audioCtx.destination);
        osc.start(now);
        osc.stop(now + 0.1);
      } catch (_) {
        // Audio feedback is best-effort only
      }
    }

    stop() {
      this._sessionToken++;
      this._running = false;
      this._mode = 'idle';
      this._mirror = false;
      this._lastLandmarks = null;
      this._fps = 0;
      this._avgInferenceMs = 0;
      this._lastFrameTs = 0;
      this._lastVideoTime = -1;
      this._errorEdgeKeys.clear();
      this._errorJoints.clear();

      if (this._rafId !== null) {
        window.cancelAnimationFrame(this._rafId);
        this._rafId = null;
      }

      if (this._activeStream) {
        try {
          this._activeStream.getTracks().forEach((track) => track.stop());
        } catch (_) {}
        this._activeStream = null;
      }

      for (const item of this._activeListeners) {
        try {
          item.target.removeEventListener(item.type, item.fn);
        } catch (_) {}
      }
      this._activeListeners = [];

      if (this._video) {
        try {
          this._video.pause();
          this._video.srcObject = null;
          this._video.removeAttribute('src');
          this._video.load();
        } catch (_) {}
      }

      if (this._activeObjectUrl) {
        try {
          URL.revokeObjectURL(this._activeObjectUrl);
        } catch (_) {}
        this._activeObjectUrl = null;
      }

      if (this._ctx && this._canvas) {
        this._ctx.fillStyle = DARK_BG;
        this._ctx.fillRect(0, 0, this._canvas.width, this._canvas.height);
      }
    }

    _teardownDomOnly() {
      if (this._resizeObserver) {
        try {
          this._resizeObserver.disconnect();
        } catch (_) {}
        this._resizeObserver = null;
      }
      if (this._container) {
        this._container.innerHTML = '';
      }
      this._video = null;
      this._canvas = null;
      this._ctx = null;
      this._container = null;
    }

    dispose() {
      this.stop();
      this._callbacks = null;
      this._teardownDomOnly();
      if (this._audioCtx && this._audioCtx.state !== 'closed') {
        this._audioCtx.close().catch(() => {});
        this._audioCtx = null;
      }
    }

    getDebugStats() {
      const trackCount = this._activeStream
        ? this._activeStream.getTracks().filter((t) => t.readyState === 'live').length
        : 0;
      return {
        activeRafCount: this._rafId !== null ? 1 : 0,
        activeStreamTrackCount: trackCount,
        activeObjectUrlCount: this._activeObjectUrl ? 1 : 0,
        activeListenerCount: this._activeListeners.length,
        delegate: this._delegate,
        modelReady: this._modelReady,
        fps: this._fps,
        avgInferenceMs: this._avgInferenceMs,
        mode: this._mode,
        running: this._running,
      };
    }

    _emitStatus(callbacks, state, message) {
      if (callbacks && typeof callbacks.onStatus === 'function') {
        callbacks.onStatus(state, message);
      }
    }

    _emitError(callbacks, message) {
      if (callbacks && typeof callbacks.onError === 'function') {
        callbacks.onError(message);
      }
    }
  }

  window.FitGoPoseBridge = new FitGoPoseBridgeImpl();
})();
