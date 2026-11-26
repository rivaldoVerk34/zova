import ffmpeg from 'fluent-ffmpeg';
import ffmpegStatic from 'ffmpeg-static';
import fs from 'fs/promises';
import path from 'path';

ffmpeg.setFfmpegPath(ffmpegStatic);

function parseFps(rateStr) {
  if (!rateStr || typeof rateStr !== 'string') return 0;
  const parts = rateStr.split('/');
  if (parts.length === 2) {
    const num = Number(parts[0]);
    const den = Number(parts[1]);
    return den > 0 && Number.isFinite(num) ? +(num / den).toFixed(2) : 0;
  }
  const val = Number(rateStr);
  return Number.isFinite(val) ? val : 0;
}

export class VideoProcessor {
  // Transcodage HLS adaptatif + audio 64k normalisé -14 LUFS (économie ~50% data audio)
  static async processToHLS(inputPath, videoId, outputDir) {
    const hlsDir = path.join(outputDir, `hls_${videoId}`);
    await fs.mkdir(hlsDir, { recursive: true });

    const masterPlaylist = path.join(hlsDir, 'master.m3u8');

    const qualities = [
      { name: '360p', width: 640, height: 360, bitrate: '700k', audioBitrate: '48k' },
      { name: '720p', width: 1280, height: 720, bitrate: '2200k', audioBitrate: '64k' },
      { name: '1080p', width: 1920, height: 1080, bitrate: '4500k', audioBitrate: '96k' },
    ];

    const variantStreams = [];

    for (const quality of qualities) {
      const outputPattern = path.join(hlsDir, `${quality.name}_%03d.ts`);
      const playlistPath = path.join(hlsDir, `${quality.name}.m3u8`);

      await new Promise((resolve, reject) => {
        ffmpeg(inputPath)
          .videoCodec('libx264')
          .audioCodec('aac')
          .size(`${quality.width}x${quality.height}`)
          .videoBitrate(quality.bitrate)
          .audioBitrate(quality.audioBitrate)
          .audioFilters('loudnorm=I=-14:TP=-1.5:LRA=11')
          .format('hls')
          .outputOptions([
            '-hls_time 6',
            '-hls_list_size 0',
            '-hls_segment_filename', outputPattern,
            '-hls_playlist_type vod',
            '-movflags +faststart',
          ])
          .output(playlistPath)
          .on('end', () => {
            variantStreams.push({
              bandwidth: parseInt(quality.bitrate, 10) * 1000,
              resolution: `${quality.width}x${quality.height}`,
              url: `${quality.name}.m3u8`,
            });
            resolve();
          })
          .on('error', reject)
          .run();
      });
    }

    let masterContent = '#EXTM3U\n#EXT-X-VERSION:3\n';
    for (const stream of variantStreams) {
      masterContent += `#EXT-X-STREAM-INF:BANDWIDTH=${stream.bandwidth},RESOLUTION=${stream.resolution}\n${stream.url}\n`;
    }
    await fs.writeFile(masterPlaylist, masterContent);

    return {
      hlsPath: `/uploads/hls/${videoId}/master.m3u8`,
      qualities: variantStreams.length,
    };
  }

  // Mixage serveur voix créateur + piste musicale avec normalisation -14 LUFS
  static async mixVideoWithMusic(videoPath, musicPath, outputPath, musicVolume = 0.25) {
    const safeVol = Math.min(1, Math.max(0, Number(musicVolume) || 0.25));
    return new Promise((resolve, reject) => {
      ffmpeg()
        .input(videoPath)
        .input(musicPath)
        .complexFilter([
          `[1:a]volume=${safeVol},aloop=loop=-1:size=2e+09[bg]`,
          '[0:a][bg]amix=inputs=2:duration=first:dropout_transition=2,loudnorm=I=-14:TP=-1.5:LRA=11[aout]',
        ])
        .outputOptions([
          '-map 0:v',
          '-map [aout]',
          '-c:v copy',
          '-c:a aac',
          '-b:a 64k',
          '-shortest',
          '-movflags +faststart',
        ])
        .output(outputPath)
        .on('end', () => resolve(outputPath))
        .on('error', reject)
        .run();
    });
  }

  // Compression ultra-légère pour notes vocales (24 kbps mono AAC, ~180 Ko/min)
  static async normalizeVoiceNote(inputPath, outputPath) {
    return new Promise((resolve, reject) => {
      ffmpeg(inputPath)
        .noVideo()
        .audioCodec('aac')
        .audioChannels(1)
        .audioFrequency(24000)
        .audioBitrate('24k')
        .audioFilters('loudnorm=I=-14:TP=-1.5:LRA=11')
        .outputOptions(['-movflags +faststart'])
        .output(outputPath)
        .on('end', () => resolve(outputPath))
        .on('error', reject)
        .run();
    });
  }

  // Générer miniature animée (GIF) en temps réel
  static async generateAnimatedThumbnail(inputPath, outputPath) {
    return new Promise((resolve, reject) => {
      ffmpeg(inputPath)
        .outputOptions([
          '-vf', 'fps=10,scale=320:-1:flags=lanczos',
          '-t', '3',
          '-loop', '0',
        ])
        .format('gif')
        .output(outputPath)
        .on('end', () => resolve(outputPath))
        .on('error', reject)
        .run();
    });
  }

  // Analyser la vidéo (métadonnées) sans eval()
  static async analyzeVideo(inputPath) {
    return new Promise((resolve, reject) => {
      ffmpeg.ffprobe(inputPath, (err, metadata) => {
        if (err) return reject(err);
        const videoStream = metadata.streams.find(s => s.codec_type === 'video');
        const audioStream = metadata.streams.find(s => s.codec_type === 'audio');
        resolve({
          duration: metadata.format.duration,
          width: videoStream?.width || 0,
          height: videoStream?.height || 0,
          codec: videoStream?.codec_name,
          audioCodec: audioStream?.codec_name || null,
          bitrate: metadata.format.bit_rate,
          fps: parseFps(videoStream?.r_frame_rate),
        });
      });
    });
  }
}

export default VideoProcessor;
