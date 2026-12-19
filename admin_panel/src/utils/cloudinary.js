export const CLOUDINARY_CLOUD_NAME = 'ehljk2aw';
export const CLOUDINARY_UPLOAD_PRESET = 'zxx9qf1r';
export const CLOUDINARY_FOLDER = 'aquapure_catalog';
export const CLOUDINARY_UPLOAD_URL = `https://api.cloudinary.com/v1_1/${CLOUDINARY_CLOUD_NAME}/image/upload`;

/**
 * Uploads an image file directly from the browser to Cloudinary using FormData.
 * Uses XMLHttpRequest so callers receive live upload progress percentage (0-100).
 * Returns ONLY the hosted Cloudinary `secure_url` string.
 */
export function uploadImageToCloudinary(file, onProgress) {
  return new Promise((resolve, reject) => {
    if (!file) {
      reject(new Error('Please select an image file first.'));
      return;
    }

    if (!file.type.startsWith('image/')) {
      reject(new Error('Only image files (JPG, PNG, WebP, etc.) are allowed.'));
      return;
    }

    if (file.size > 10 * 1024 * 1024) {
      reject(new Error('Image size must be under 10 MB.'));
      return;
    }

    const formData = new FormData();
    formData.append('file', file);
    formData.append('upload_preset', CLOUDINARY_UPLOAD_PRESET);
    formData.append('folder', CLOUDINARY_FOLDER);

    const xhr = new XMLHttpRequest();
    xhr.open('POST', CLOUDINARY_UPLOAD_URL, true);

    xhr.upload.onprogress = (event) => {
      if (event.lengthComputable && typeof onProgress === 'function') {
        const pct = Math.min(99, Math.round((event.loaded / event.total) * 100));
        onProgress(pct);
      }
    };

    xhr.onload = () => {
      let payload = {};
      try {
        payload = JSON.parse(xhr.responseText || '{}');
      } catch {
        payload = {};
      }

      if (xhr.status >= 200 && xhr.status < 300 && payload.secure_url) {
        if (typeof onProgress === 'function') onProgress(100);
        resolve(payload.secure_url);
      } else {
        const message =
          payload?.error?.message ||
          `Cloudinary upload failed (HTTP ${xhr.status}).`;
        reject(new Error(message));
      }
    };

    xhr.onerror = () => {
      reject(
        new Error(
          'Network error while uploading to Cloudinary. Please check your connection.',
        ),
      );
    };

    xhr.send(formData);
  });
}
