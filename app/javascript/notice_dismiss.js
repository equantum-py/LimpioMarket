// Pequeñas confirmaciones descartables; respeta lectores de pantalla.
const scheduleNotices = () => {
  document.querySelectorAll('[data-dismissible-notice]').forEach((notice) => {
    if (notice.dataset.noticeScheduled) return;
    notice.dataset.noticeScheduled = 'true';
    if (notice.classList.contains('is-success')) {
      window.setTimeout(() => { if (notice.isConnected) notice.remove(); }, 5000);
    }
  });
};
document.addEventListener('turbo:load', scheduleNotices);
document.addEventListener('DOMContentLoaded', scheduleNotices);
