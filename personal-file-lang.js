(function () {
  var lang = 'he';
  try {
    var q = new URL(location.href).searchParams.get('lang');
    if (q === 'en' || q === 'he') lang = q;
    else {
      var stored = (localStorage.getItem('mh-lang') || '').trim().toLowerCase();
      if (stored === 'en' || stored === 'he') lang = stored;
    }
  } catch (e) {}
  document.documentElement.lang = lang === 'en' ? 'en' : 'he';
  document.documentElement.dir = lang === 'en' ? 'ltr' : 'rtl';
})();
