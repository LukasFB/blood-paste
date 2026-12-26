const watch = document.querySelector('.watch');
const dialog = document.querySelector('dialog');
const video = dialog.querySelector('video');

watch.addEventListener('click', event => {
  if (!dialog.showModal || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
  event.preventDefault();
  dialog.showModal();
  video.play().catch(() => {
    // The native controls remain available if playback needs a second tap.
  });
});

dialog.addEventListener('click', event => {
  if (event.target === dialog) dialog.close();
});

dialog.addEventListener('close', () => {
  video.pause();
  video.currentTime = 0;
});
