import ffmpeg from 'fluent-ffmpeg';
import ffmpegStatic from 'ffmpeg-static';
import fs from 'fs/promises';
import path from 'path';
import { spawn } from 'child_process';
import { db } from '../config/database.js';
import { redis } from '../config/redis.js';

ffmpeg.setFfmpegPath(ffmpegStatic);

export class VideoProcessor {
  // Transcodage en temps réel avec HLS
  static async processToHLS(inputPath, videoId, outputDir) {
    const hlsDir = path.join(outputDir, `hls_${videoId}`);
    await fs.mkdir(hlsDir, { recursive: true });
    
    const masterPlaylist = path.join(hlsDir, 'master.m3u8');
    
    // Résolutions : 360p, 720p, 1080p
    const qualities = [
      { name: '360p', width: 640, height: 360, bitrate: '800k' },
      { name: '720p', width: 1280, height: 720, bitrate: '2500k' },
      { name: '1080p', width: 1920, height: 1080, bitrate: '5000k' }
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
          .audioBitrate('128k')
          .format('hls')
          .outputOptions([
            '-hls_time 6',
            '-hls_list_size 0',
            '-hls_segment_filename', outputPattern,
            '-hls_playlist_type vod',
            '-movflags +faststart'
          ])
          .output(playlistPath)
          .on('end', () => {
            variantStreams.push({
              bandwidth: parseInt(quality.bitrate) * 1000,
              resolution: `${quality.width}x${quality.height}`,
              url: `${quality.name}.m3u8`
            });
            resolve();
          })
          .on('error', reject)
          .run();
      });
    }
    
    // Créer le master playlist
    let masterContent = '#EXTM3U\n#EXT-X-VERSION:3\n';
    for (const stream of variantStreams) {
      masterContent += `#EXT-X-STREAM-INF:BANDWIDTH=${stream.bandwidth},RESOLUTION=${stream.resolution}\n${stream.url}\n`;
    }
    await fs.writeFile(masterPlaylist, masterContent);
    
    return {
      hlsPath: `/uploads/hls/${videoId}/master.m3u8`,
      qualities: variantStreams.length
    };
  }
  
  // Générer miniature animée (GIF) en temps réel
  static async generateAnimatedThumbnail(inputPath, outputPath) {
    return new Promise((resolve, reject) => {
      ffmpeg(inputPath)
        .outputOptions([
          '-vf', 'fps=10,scale=320:-1:flags=lanczos',
          '-t', '3',
          '-loop', '0'
        ])
        .format('gif')
        .output(outputPath)
        .on('end', () => resolve(outputPath))
        .on('error', reject)
        .run();
    });
  }
  
  // Analyser la vidéo (métadonnées)
  static async analyzeVideo(inputPath) {
    return new Promise((resolve, reject) => {
      ffmpeg.ffprobe(inputPath, (err, metadata) => {
        if (err) reject(err);
        const videoStream = metadata.streams.find(s => s.codec_type === 'video');
        const audioStream = metadata.streams.find(s => s.codec_type === 'audio');
        resolve({
          duration: metadata.format.duration,
          width: videoStream?.width || 0,
          height: videoStream?.height || 0,
          codec: videoStream?.codec_name,
          bitrate: metadata.format.bit_rate,
          fps: eval(videoStream?.r_frame_rate) || 0
        });
      });
    });
  }
}

export default VideoProcessor;
