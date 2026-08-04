let recordedVideoBlob: Blob | null = null;

export const videoStore = {
  setBlob: (blob: Blob) => {
    recordedVideoBlob = blob;
  },
  getBlob: () => recordedVideoBlob,
  clear: () => {
    recordedVideoBlob = null;
  }
};
