// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get trackConfiguratorTitle => 'Configura tu práctica';

  @override
  String get trackConfiguratorTotalDuration => 'Duración total';

  @override
  String get trackConfiguratorPauses => 'Pausas entre la voz';

  @override
  String trackConfiguratorAfter(String title) {
    return 'Después de \"$title\"';
  }

  @override
  String get trackConfiguratorReset => 'Restablecer';

  @override
  String get trackConfiguratorDecreasePause => 'Reduce la pausa';

  @override
  String get trackConfiguratorIncreasePause => 'Aumenta la pausa';

  @override
  String get trackConfiguratorStart => 'Comenzar';

  @override
  String get trackConfiguratorError =>
      'No se pudo preparar el audio. Inténtalo de nuevo.';

  @override
  String get trackConfiguratorConflict =>
      'La meditación cambió. Vuelve a abrirla.';

  @override
  String get trackAudioUnavailable =>
      'Esta meditación todavía no está disponible.';

  @override
  String get appName => 'Intronauts';

  @override
  String get licenses => 'Licencias';

  @override
  String get basedOnMeditoCredit =>
      'Basada en Medito, software libre (AGPL v3)';

  @override
  String get privacyPolicyTitle => 'Política de Privacidad';

  @override
  String get unableToOpenPrivacyPolicy =>
      'No se puede abrir la política de privacidad';

  @override
  String get meditoUrl => 'https://meditofoundation.org/';

  @override
  String get downloads => 'Descargas';

  @override
  String get volume => 'Volumen';

  @override
  String get home => 'Inicio';

  @override
  String get backgroundSoundDownloadFailed =>
      'No se pudo descargar. Toca para reintentar.';

  @override
  String get none => 'Ninguno';

  @override
  String get removed => 'Eliminado';

  @override
  String get undo => 'Deshacer';

  @override
  String get reorder => 'Reordenar';

  @override
  String get meditationProducts => 'Tienda para Apoyar';

  @override
  String get blackFridayTitle => 'Apoya Meditación Gratuita';

  @override
  String get blackFridaySubtitle =>
      'Este Black Friday, apoya la meditación gratuita para todos. Tu compra ayuda a mantener Medito gratis y accesible para millones en todo el mundo';

  @override
  String get blackFridaySeeAllButton => 'Visitar tienda';

  @override
  String get fromPrefix => 'De ';

  @override
  String get emptyDownloadsMessage =>
      'Parece que aún no has descargado nada. Las descargas son útiles para ahorrar datos móviles o para acceder a sesiones en lugares sin señal.';

  @override
  String get meanWhileListen => 'Mientras tanto, puedes escuchar tu';

  @override
  String get retrying => 'Reintentando...';

  @override
  String get tryAgain => 'Intentar de nuevo';

  @override
  String get retry => 'Reintentar';

  @override
  String get statsSuccess => 'Estadísticas actualizadas';

  @override
  String get shareStatsText =>
      'Estoy practicando meditación con Intronauts. Ven a practicar conmigo 💜';

  @override
  String get backgroundSounds => 'Sonido de fondo';

  @override
  String get x06 => 'x0.6';

  @override
  String get x07 => 'x0.7';

  @override
  String get x08 => 'x0.8';

  @override
  String get x09 => 'x0.9';

  @override
  String get x1 => 'x1';

  @override
  String get searchMeditations => 'Buscar meditaciones';

  @override
  String get search => 'Buscar';

  @override
  String get searchEmptyHint =>
      'Encuentra un pack o una sesión. Prueba con dormir, ansiedad o concentración.';

  @override
  String get share => 'Compartir';

  @override
  String get tapToShare => 'Toca para compartir';

  @override
  String get id => 'id';

  @override
  String get env => 'env';

  @override
  String get email => 'email';

  @override
  String get appVersion => 'appVersion';

  @override
  String get deviceModel => 'deviceModel';

  @override
  String get deviceOs => 'deviceOs';

  @override
  String get devicePlatform => 'devicePlatform';

  @override
  String get buildNumber => 'buildNumber';

  @override
  String get debugInfo => 'Información de depuración';

  @override
  String get explore => 'Explorar';

  @override
  String get welcome => '👋 Bienvenido';

  @override
  String get thanksForSharing => 'Gracias por compartir  💜';

  @override
  String get thanksForSharingNeutral => 'Cara feliz';

  @override
  String get thanksForSharingHappy => 'Cara neutral';

  @override
  String get thanksForSharingSad => 'Cara triste';

  @override
  String get min => 'min';

  @override
  String get hey => '👋 Hola';

  @override
  String get someThingWentWrong => 'Algo salió mal';

  @override
  String get invalidEmail => 'Correo electrónico inválido.';

  @override
  String get emailForReceipt => 'Correo electrónico para recibo';

  @override
  String get emailForReceiptDescription =>
      'Enviaremos el recibo de tu donación a esta dirección de correo electrónico. Esto nos ayuda a identificar tu pago para soporte y registros.';

  @override
  String get fieldRequired => 'Campo requerido';

  @override
  String get invalidInput => 'Entrada inválida';

  @override
  String get connectionTimeout => 'Error de tiempo de espera de conexión';

  @override
  String get noInternetConnection => 'Sin conexión a internet';

  @override
  String get badRequest => 'Solicitud incorrecta';

  @override
  String get unauthorizedRequest =>
      'Sesión expirada - por favor inicia sesión de nuevo';

  @override
  String get accessForbidden => 'Acceso prohibido';

  @override
  String get apiNotFound => 'API no encontrada';

  @override
  String get anErrorOccurred =>
      'Ocurrió un error desconocido. O tenemos problemas o estás sin conexión.';

  @override
  String get unableToLoadAudio =>
      'No se puede cargar el audio. Por favor regresa e inténtalo de nuevo';

  @override
  String get loadingError =>
      'Parece que estás sin conexión o hubo un pequeño problema de nuestro lado';

  @override
  String get timeout =>
      '¡Ups! Parece que hubo un error. Si el problema persiste, cierra la aplicación e inténtalo de nuevo.';

  @override
  String get connectivityError =>
      'Asegúrate de estar conectado a internet para usar Intronauts';

  @override
  String get howDoYouFeel => '¿Cómo te sientes después de esta sesión?';

  @override
  String get yourFeedbackHelpsUs =>
      'Tus comentarios nos ayudan a mejorar nuestro contenido y te permiten reflexionar sobre tu experiencia.';

  @override
  String get didYouKnow => '¿Sabías que?';

  @override
  String get meditoReliesOnYourDonationsToSurvive =>
      'Medito depende únicamente de tus donaciones para sobrevivir. Producimos contenido gratuito para ayudar a la humanidad.';

  @override
  String get pickTimeHelpText => 'Selecciona la hora de tu recordatorio diario';

  @override
  String get reminderNotificationScheduled =>
      'Notificación de recordatorio programada a las';

  @override
  String get dailyReminderTitle => 'Recordatorio Diario';

  @override
  String get setFor => 'Configurado para';

  @override
  String get signInSignUp => 'Iniciar sesión / Registrarse';

  @override
  String get settings => 'Configuración';

  @override
  String get stats => 'Estadísticas';

  @override
  String get history => 'Historial';

  @override
  String get reminderNotificationCleared => 'Recordatorio cancelado';

  @override
  String get cancel => 'Cancelar';

  @override
  String get areYouSure => '¿Estás seguro?';

  @override
  String get requestPermission => 'Solicitar Permiso';

  @override
  String get reminderPermissions => 'Permisos de Recordatorio';

  @override
  String get weNeedYourPermissionReminder =>
      'Necesitamos permiso para enviarte recordatorios sobre el seguimiento de tu progreso de meditación. Esto te ayuda a mantener la consistencia en tu práctica.';

  @override
  String get syncWithHealth => 'Sincronizar con Apple Health';

  @override
  String get syncWithHealthConnect => 'Sincronizar con Health Connect';

  @override
  String get permissionExplanation =>
      'Permisos configurados. Para cambiarlos, ve a Configuración > Privacidad y Seguridad > Salud > Intronauts';

  @override
  String get permissionExplanationAndroid =>
      'Permisos configurados. Para cambiarlos, abre Health Connect desde los ajustes del dispositivo.';

  @override
  String get healthConnectNotInstalled =>
      'Health Connect es necesario para sincronizar. ¿Instalarlo desde Play Store?';

  @override
  String get confirmDeletionTitle => 'Confirmar Eliminación';

  @override
  String get confirmDeletionFromPlayerTitle => 'Ya Descargado';

  @override
  String get confirmDeletionFromPlayerMessage =>
      'Esta meditación ya está en tus descargas. ¿Quieres eliminarla?';

  @override
  String get confirmDeletionMessage => '¿Estás seguro de que quieres eliminar';

  @override
  String get delete => 'Eliminar';

  @override
  String get copy => 'Copiar';

  @override
  String get debugInfoCopied =>
      'Información de depuración copiada al portapapeles';

  @override
  String get goToDownloads => 'Ir a Descargas';

  @override
  String get signInSuccess => 'Inicio de sesión exitoso';

  @override
  String get signInError =>
      'Error al iniciar sesión. Por favor inténtalo de nuevo.';

  @override
  String get backgroundSoundsDisabled =>
      'Los sonidos de fondo están deshabilitados para esta pista';

  @override
  String get neww => 'Nuevo';

  @override
  String get statsLoadError =>
      'No se pueden cargar las estadísticas. Por favor inténtalo más tarde.';

  @override
  String get statsLoading => 'Cargando estadísticas...';

  @override
  String get loading => 'Cargando...';

  @override
  String get statsErrorRetry => 'Reintentar';

  @override
  String get consistencyScore => 'Constancia';

  @override
  String get totalTracksCompleted => 'Prácticas completas';

  @override
  String get totalTimeListened => 'Tiempo de práctica';

  @override
  String get days => 'días';

  @override
  String get day => 'día';

  @override
  String get hours => 'h';

  @override
  String get hoursFull => 'horas';

  @override
  String get hourFull => 'hora';

  @override
  String get minute => 'minuto';

  @override
  String get showConsistencyScore => 'Mostrar constancia';

  @override
  String get gotIt => 'Entendido';

  @override
  String get signUpLogInTitle => 'Iniciar sesión en Intronauts';

  @override
  String get createAccountTitle => 'Crear cuenta';

  @override
  String get signInAgain => 'Iniciar sesión de nuevo';

  @override
  String get emailLabel => 'Correo electrónico';

  @override
  String get createAccountButtonText => 'Crear Cuenta';

  @override
  String get createAccountLogInButtonText => 'Iniciar sesión o Registrarse';

  @override
  String get getStarted => 'Empezar';

  @override
  String get splashSignInOrSignUp => 'Iniciar sesión o registrarse';

  @override
  String get sendMeMyPasswordText => 'Continuar';

  @override
  String get logInButtonText => 'Iniciar Sesión';

  @override
  String get authenticationFailed => 'Autenticación fallida';

  @override
  String get invalidVerificationCode =>
      'Código de verificación inválido. Por favor, inténtalo de nuevo.';

  @override
  String get errorPrefix => 'Error: ';

  @override
  String retryInSeconds(Object seconds) {
    return 'Reintentar en $seconds s';
  }

  @override
  String resendCodeInSeconds(Object seconds) {
    return 'Reenviar código en $seconds s';
  }

  @override
  String get byContinuingAgreeTo => 'Al continuar, aceptas nuestros ';

  @override
  String get andText => ' y ';

  @override
  String get emailVerificationText =>
      'Te enviaremos un código por correo electrónico para verificar tu cuenta';

  @override
  String get createAccountBenefits =>
      '◦ Rastrea tu viaje de atención plena \\n◦ Nunca pierdas tu progreso de meditación\\n◦ Construye una práctica de meditación duradera 💜';

  @override
  String get loginBenefits =>
      '• Descarga tus datos guardados previamente\\n• Continúa tu viaje de meditación desde donde lo dejaste';

  @override
  String get accountTransitionWarningTitle => '¡Espera!';

  @override
  String get loginWarningQuestion =>
      '¿Quieres continuar con este correo electrónico?';

  @override
  String get loginWarningExplanation =>
      'Si ya tienes una cuenta de Intronauts:\n• Tus datos de meditación anteriores se descargarán\n• Tu progreso actual no guardado se perderá\n\nSi eres nuevo en Intronauts:\n• Se creará una nueva cuenta\n• Tu progreso actual se guardará en esta cuenta';

  @override
  String get createNewAccount => 'Crear Nueva Cuenta';

  @override
  String get continueLogin => 'Sí, continuar';

  @override
  String get cancelAction => 'Cancelar';

  @override
  String get goBack => 'Regresar';

  @override
  String get userProfileTitle => 'Perfil de Usuario';

  @override
  String get userProfileEmailLabel => 'Correo electrónico:';

  @override
  String get signOutButtonText => 'Cerrar Sesión';

  @override
  String get signOutSuccessMessage => 'Has cerrado sesión exitosamente';

  @override
  String get signOutErrorMessage =>
      'Error al cerrar sesión. Por favor inténtalo de nuevo.';

  @override
  String get deleteAccountTitle => 'Eliminar Cuenta';

  @override
  String get deleteAccountConfirmation =>
      'Esto elimina tu cuenta de forma permanente, incluidas tus estadísticas y favoritos. No se puede deshacer.';

  @override
  String get deleteAccountButtonText => 'Borrar cuenta';

  @override
  String get accountMarkedForDeletion =>
      'Tu cuenta ha sido marcada para eliminación.';

  @override
  String get deleteAccountError => 'Error al eliminar la cuenta.';

  @override
  String get deleteAccountDonationNotice =>
      'Eliminar tu cuenta no cancela una donación recurrente (mensual o anual). Puedes cancelarla en el portal de donaciones con el correo con el que donaste.';

  @override
  String get deleteAccountManageDonations => 'Gestionar donaciones';

  @override
  String get deleteAccountReasonTitle => '¿Por qué te vas?';

  @override
  String get deleteAccountReasonSubtitle =>
      'Es opcional, pero nos ayuda a mejorar Intronauts.';

  @override
  String get deleteAccountReasonNotUsing => 'Ya no la uso';

  @override
  String get deleteAccountReasonPrivacy => 'Preocupaciones de privacidad';

  @override
  String get deleteAccountReasonSwitchingApp => 'Me cambio a otra app';

  @override
  String get deleteAccountReasonTechnicalIssues => 'Problemas técnicos';

  @override
  String get deleteAccountReasonTooManyNotifications =>
      'Demasiadas notificaciones';

  @override
  String get deleteAccountReasonOther => 'Otra cosa';

  @override
  String get deleteAccountDetailsHint =>
      '¿Algo más que quieras contarnos? (opcional)';

  @override
  String get deleteAccountFinalButton => 'Eliminar mi cuenta';

  @override
  String get deleteAccountFailed =>
      'No se pudo eliminar la cuenta, inténtalo de nuevo.';

  @override
  String get deleteAccountUnconfirmed =>
      'No pudimos confirmar que tu cuenta se eliminó. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get accountDeletedTitle => 'Tu cuenta ha sido eliminada';

  @override
  String get accountDeletedBody =>
      'Tu perfil, estadísticas y favoritos se han eliminado. Puedes seguir usando Intronauts sin una cuenta.';

  @override
  String get accountMarkedForDeletionError =>
      'Esta cuenta ha sido marcada para eliminación y no se puede acceder.';

  @override
  String get faqTitle => 'Preguntas Frecuentes';

  @override
  String get editStatsTitle => 'Editar estadísticas';

  @override
  String get telegramTitle => 'Únete a nuestra comunidad de Telegram';

  @override
  String get whatsappTitle => 'Síguenos en WhatsApp';

  @override
  String get donateTitle => 'Donar';

  @override
  String get contactUsTitle => 'Contáctanos';

  @override
  String get accountTitle => 'Cuenta';

  @override
  String get path => 'Ruta';

  @override
  String get stepTitle => 'Paso';

  @override
  String get completed => 'Completado';

  @override
  String get locked => 'Bloqueado';

  @override
  String get pathLoadError =>
      'Error al cargar la ruta. Por favor inténtalo de nuevo.';

  @override
  String get stepCompleted => '¡Paso completado!';

  @override
  String get stepCompletionError =>
      'Error al completar el paso. Por favor inténtalo de nuevo.';

  @override
  String get meditatedOutsideApp =>
      '¿Meditaste fuera de la aplicación? Escucha la última sesión desbloqueada para desbloquear el siguiente paso en la ruta';

  @override
  String get enterMeditationDuration =>
      'Por favor ingresa la duración de tu meditación fuera de la aplicación';

  @override
  String get meditationMarkingError =>
      'Error al marcar la meditación. Por favor inténtalo de nuevo.';

  @override
  String get listenToUnlockNextStep =>
      'Escucha la última sesión desbloqueada para desbloquear el siguiente paso en la aplicación';

  @override
  String get unknownTaskType => 'Tipo de tarea desconocido';

  @override
  String get invalidDuration =>
      'Duración inválida. Por favor ingresa un número positivo.';

  @override
  String get submit => 'Enviar';

  @override
  String get journalEntry => 'Entrada de Diario';

  @override
  String get writeYourJournalEntryHere =>
      'Escribe tu entrada de diario aquí...';

  @override
  String get journalEntrySaved => 'Entrada de diario guardada';

  @override
  String get sessionCompleted => '¡Sesión completada exitosamente!';

  @override
  String get taskUpdateError =>
      'Error al actualizar la tarea. Por favor inténtalo de nuevo.';

  @override
  String get syncingPath => 'Sincronizando tu progreso...';

  @override
  String get stepLocked => 'Completa los pasos anteriores para desbloquear';

  @override
  String get duration => 'Duración';

  @override
  String get tapToReadArticle => 'Toca para leer el artículo';

  @override
  String get monday => 'L';

  @override
  String get tuesday => 'M';

  @override
  String get wednesday => 'M';

  @override
  String get thursday => 'J';

  @override
  String get friday => 'V';

  @override
  String get saturday => 'S';

  @override
  String get sunday => 'D';

  @override
  String get dailyPracticeMessage => 'Volver es la práctica.';

  @override
  String get dailyQuote => 'Cita Diaria';

  @override
  String get termsOfService => 'Términos de Servicio';

  @override
  String get privacyPolicy => 'Política de Privacidad';

  @override
  String get offlineMode =>
      'Ahora estás en modo sin conexión debido a un error.';

  @override
  String get addToSiri => 'Agregar a Siri';

  @override
  String get shareTrack => 'Compartir Pista';

  @override
  String get open => 'Abrir';

  @override
  String shareTrackText(Object link, Object trackName) {
    return 'Tómate un momento para respirar. Prueba esta sesión de meditación: \"$trackName\" en Intronauts. $link';
  }

  @override
  String sharePackText(Object link, Object packName) {
    return '¡Explora $packName en Intronauts! $link #Meditación #Mindfulness';
  }

  @override
  String get followingDeepLink => 'Siguiendo enlace profundo...';

  @override
  String get invalidDeepLink => 'Enlace profundo inválido';

  @override
  String get deepLinkError => 'No se puede manejar el enlace profundo';

  @override
  String get statsInitError =>
      'La sincronización de estadísticas puede haber fallado. Por favor verifica tu conexión.';

  @override
  String get appInitError =>
      'Error en la inicialización de la aplicación. Entrando en modo sin conexión.';

  @override
  String get noConnection => 'Sin conexión';

  @override
  String get continueAsGuest => 'Continuar';

  @override
  String get isMonthlyDonor => 'd';

  @override
  String get otpLabel => 'Ingresa el código de verificación';

  @override
  String get invalidOtpError =>
      'Por favor ingresa un código válido de 6 dígitos';

  @override
  String get otpSentSuccess =>
      'Revisa tu correo electrónico para el código de verificación';

  @override
  String get otpInstructions => 'Ingresa el código que acabamos de enviar a';

  @override
  String get resendCode => '¿No recibiste el código? Reenvíalo';

  @override
  String get verifyOtpButtonText => 'Continuar';

  @override
  String get warningTitle => 'Advertencia';

  @override
  String get localStatsWarning =>
      'Iniciar sesión en una nueva cuenta resultará en la pérdida de tus estadísticas locales actuales. ¿Deseas continuar?';

  @override
  String get proceed => 'Continuar';

  @override
  String get errorNotFound => 'Recurso no encontrado';

  @override
  String get requestOtpBeforeDeepLink =>
      'Solicita primero un código OTP antes de usar un enlace profundo';

  @override
  String get shortcutsTitle => 'Accesos Directos';

  @override
  String get carouselTitle => 'Destacados';

  @override
  String get quoteTitle => 'Cita Diaria';

  @override
  String get customization => 'Personalización';

  @override
  String get customiseHomeLayout => 'Organizar Diseño de Inicio';

  @override
  String get featuresIntegrations => 'Características e Integraciones';

  @override
  String get account => 'Cuenta';

  @override
  String get supportCommunity => 'Apoyo y Comunidad';

  @override
  String get helpLegal => 'Ayuda y Legal';

  @override
  String get advanced => 'Avanzado';

  @override
  String get restorePreviousStats => 'Restaurar estadísticas anteriores';

  @override
  String get restorePreviousStatsExplainer =>
      'Elige una copia para restaurar. Las copias se guardan automáticamente cuando se sincronizan tus estadísticas, y las 20 más recientes se conservan en este dispositivo, incluidas las de otras cuentas que hayas usado aquí.';

  @override
  String get noBackupsAvailable =>
      'Aún no hay copias de estadísticas en este dispositivo.';

  @override
  String backupSummary(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sesiones',
      one: '1 sesión',
    );
    return '$_temp0 · $minutes min';
  }

  @override
  String get restoreStatsConfirmTitle => '¿Restaurar estas estadísticas?';

  @override
  String get restoreStatsConfirmBody =>
      'Tus estadísticas actuales en este dispositivo se sustituirán por la copia seleccionada, y la copia se subirá a la cuenta actualmente conectada. Esta acción no se puede deshacer.';

  @override
  String get restore => 'Restaurar';

  @override
  String get restoreStatsSuccess => 'Estadísticas restauradas';

  @override
  String get restoreStatsFailed =>
      'No se pudieron restaurar las estadísticas. Inténtalo de nuevo.';

  @override
  String daysSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días seleccionados',
      one: '1 día seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get newSessions => 'Nuevas sesiones';

  @override
  String get addSessionsToSelectedDays =>
      'Añadir sesiones a los días seleccionados';

  @override
  String addSessionsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Añadir $count sesiones',
      one: 'Añadir 1 sesión',
    );
    return '$_temp0';
  }

  @override
  String daysAlreadyHaveSession(int filled, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      filled,
      locale: localeName,
      other: '$filled de $total días ya tienen una sesión y se omitirán.',
      one: '1 de $total días ya tiene una sesión y se omitirá.',
    );
    return '$_temp0';
  }

  @override
  String get minutesPerDayOptional => 'Minutos por día (opcional)';

  @override
  String get onboarding => 'Incorporación';

  @override
  String get enableNotificationsTitle =>
      'Mantente en el Camino con Recordatorios de Meditación';

  @override
  String get enableNotificationsBody =>
      'Habilita las notificaciones para que nunca te pierdas una sesión.';

  @override
  String get enableNotificationsTitleLearn => 'Sigue aprendiendo';

  @override
  String get enableNotificationsBodyLearn =>
      'Un recordatorio diario es lo que más ayuda a los principiantes a mantener la práctica.';

  @override
  String get enableNotificationsTitleHabit => 'Crea el hábito que buscas';

  @override
  String get enableNotificationsBodyHabit =>
      'Las personas que configuran un recordatorio tienen muchas más probabilidades de meditar con regularidad.';

  @override
  String get enableNotificationsTitleStress => 'Hazlo parte de tu día';

  @override
  String get enableNotificationsBodyStress =>
      'Solo unos minutos al día bastan para empezar a notar la diferencia.';

  @override
  String get enableNotificationsCta => 'Habilitar Notificaciones';

  @override
  String get notificationPreviewTimestamp => 'ahora';

  @override
  String get notificationPreviewTitleB => 'El cojín sigue aquí';

  @override
  String get notificationPreviewBodyB => 'Un minuto basta, cuando quieras.';

  @override
  String onboardingStepIndicator(int current, int total) {
    return 'Paso $current de $total';
  }

  @override
  String onboardingReminderCurrentlySet(String time) {
    return 'Recordatorio diario configurado para las $time';
  }

  @override
  String get reminderChipsQuestion => '¿Cuándo vas a meditar?';

  @override
  String get reminderSlotMorning => 'Mañana';

  @override
  String get reminderSlotAfternoon => 'Tarde';

  @override
  String get reminderSlotEvening => 'Noche';

  @override
  String get reminderSlotNight => 'Antes de dormir';

  @override
  String get reminderSlotCustom => 'Elegir mi propia hora';

  @override
  String get notificationsBlockedTitle =>
      'Las notificaciones están desactivadas';

  @override
  String get notificationsBlockedBody =>
      'Intronauts no puede enviarte recordatorios porque las notificaciones están desactivadas para la aplicación en los ajustes de tu teléfono. Puedes volver a activarlas ahí.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get turnOnInSettings => 'Activar en ajustes';

  @override
  String get notificationsBlockedSubtitle =>
      'Desactivadas en los ajustes del teléfono';

  @override
  String get reminderPrimerTitle => 'Un momento';

  @override
  String get reminderPrimerBody =>
      'Tu teléfono te pedirá permiso para enviarte notificaciones. Acéptalo para que podamos enviarte un recordatorio diario para meditar.';

  @override
  String get reminderPrimerContinue => 'Continuar';

  @override
  String get reminderCustomCancelled =>
      'Aún no has elegido una hora: elige una arriba u omite por ahora.';

  @override
  String get reminderTitle => 'Recordatorio diario';

  @override
  String get reminderOff => 'Desactivado';

  @override
  String get reminderTurnOff => 'Desactivar recordatorios';

  @override
  String get onboardingBatteryTitle =>
      'Mantén las Meditaciones Sin Interrupciones';

  @override
  String get onboardingBatteryBody =>
      'Tu teléfono puede interrumpir Intronauts durante una sesión. Desactiva la optimización de batería para evitarlo.';

  @override
  String get onboardingBatteryOptimize => 'Desactivar Optimización de Batería';

  @override
  String get skipForNow => 'Omitir por Ahora';

  @override
  String get skip => 'Omitir';

  @override
  String get donationTitle =>
      'Millones encuentran calma aquí gratis. Ayuda a que siga así.';

  @override
  String get donationBody =>
      'Medito es gestionado por un pequeño equipo sin fines de lucro. Sin anuncios, sin inversores, sin muros de pago — solo donaciones de personas que usan la app.';

  @override
  String get donationPrimerCta => 'Descubre cómo ayudar';

  @override
  String get donateNow => 'Conviértete en colaborador';

  @override
  String get noThanks => 'No gracias';

  @override
  String get next => 'Siguiente';

  @override
  String get remindLater => 'Recordármelo Más Tarde';

  @override
  String get allSetTitle => '¡Todo Listo!';

  @override
  String get startMeditating => 'Comenzar a Meditar';

  @override
  String get trackingPermissionTitle => 'Ayúdanos a mejorar Intronauts';

  @override
  String get trackingPermissionBody =>
      'Tu privacidad importa. Usamos datos anónimos para entender cómo se usa Intronauts y así mejorarlo para todos. Nunca recopilamos información personal ni vendemos tus datos.';

  @override
  String get trackingPermissionPrivacyNote =>
      'Tus datos siguen siendo anónimos y nunca se comparten con terceros.';

  @override
  String get trackingPermissionAllow => 'Continuar';

  @override
  String get onboardingFirstMeditationTitle => 'Tu primera meditación';

  @override
  String get onboardingFirstMeditationHook => 'Tu primer momento de calma.';

  @override
  String get onboardingFirstMeditationDuration => 'Poco más de 2 minutos';

  @override
  String get onboardingFirstMeditationSubtitle =>
      'No hay nada que hacer bien. Solo relájate y escucha.';

  @override
  String get onboardingFirstMeditationBegin => 'Empezar';

  @override
  String get onboardingFirstMeditationSkip => 'Quizás más tarde';

  @override
  String get onboardingFirstMeditationSkipShort => 'Omitir';

  @override
  String get onboardingFirstMeditationDone => 'Eso es todo. Acabas de meditar.';

  @override
  String get onboardingFirstMeditationContinue => 'Continuar';

  @override
  String get splashHeadline => 'Meditación Hecha Simple';

  @override
  String get splashSubtitle =>
      'Gratis para siempre. Sin anuncios. Sin ánimo de lucro.';

  @override
  String get splashBenefit1Subtitle =>
      'Explora horas de meditaciones guiadas, cursos avanzados y más. Sin muro de pago.';

  @override
  String get splashBenefit2Subtitle =>
      'Mantente motivado diariamente, rastrea el progreso y construye hábitos duraderos.';

  @override
  String get splashBenefit3Subtitle =>
      'Las donaciones nos mantienen funcionando para que todos puedan acceder a la atención plena—sin necesidad de anuncios.';

  @override
  String get continueText => 'Continuar';

  @override
  String get setReminderB => 'Recuérdamelo Cada Día';

  @override
  String get donationContinueToPayment => 'Continuar al pago';

  @override
  String get donationEmailLabel => 'Correo electrónico';

  @override
  String get donationEmailHelper =>
      'Para tu recibo y para gestionar tu donación.';

  @override
  String get donationEmailRequired =>
      'Introduce tu correo para poder enviarte el recibo.';

  @override
  String get donationEmailInvalid =>
      'Ese correo electrónico no parece correcto.';

  @override
  String emailTypoSuggestion(String email) {
    return '¿Quisiste decir $email?';
  }

  @override
  String get emailTypoDialogTitle => 'Revisa tu correo';

  @override
  String emailTypoDialogTyped(String email) {
    return 'Escribiste $email.';
  }

  @override
  String get emailTypoUseSuggestion => 'Usar este';

  @override
  String get emailTypoKeepTyped => 'Dejar el mío';

  @override
  String get donationThankYouTitle => '¡Gracias por Tu Apoyo!';

  @override
  String get donationThankYouBody =>
      'Tu generosidad ayuda a mantener Medito gratis y accesible para todos. Estamos profundamente agradecidos por tu contribución a difundir la atención plena en todo el mundo.';

  @override
  String get donationVisitFoundation => 'Visitar Fundación Medito';

  @override
  String get donationContinue => 'Continuar';

  @override
  String get notNow => 'Ahora no';

  @override
  String get helpTitle => 'Ayuda';

  @override
  String get meditationInterruptionTitle =>
      'Las meditaciones se detienen inesperadamente';

  @override
  String get meditationInterruptionContent =>
      'Esto probablemente se debe a la configuración de optimización de batería de tu teléfono. Visita DontKillMyApp.com para instrucciones específicas sobre cómo permitir que Intronauts funcione correctamente en segundo plano en tu dispositivo.';

  @override
  String get supportTitle => 'Quiero apoyarte';

  @override
  String get supportContent =>
      'Puedes apoyar a la Fundación Medito a través de varios métodos';

  @override
  String get stopDonationTitle => 'Quiero detener mi donación mensual';

  @override
  String get stopDonationContent =>
      'Ve al portal de donaciones. Necesitas la dirección de correo electrónico que usaste para configurarlas';

  @override
  String get statsWrongTitle => 'Mis estadísticas están mal';

  @override
  String get statsWrongContent =>
      'Puedes editarlas en la página dedicada de edición de estadísticas.';

  @override
  String get contactUsContent =>
      'Si tienes alguna pregunta no abordada en esta página, algún comentario, o si necesitas asistencia, intenta actualizar la aplicación. Si eso no ayuda, por favor contáctanos. ¡Estamos aquí para ayudar!';

  @override
  String get contactUsActionText => 'Contáctanos';

  @override
  String get downloadTracksTitle => 'Cómo descargar pistas';

  @override
  String get downloadTracksContent =>
      'Para descargar una pista, comienza reproduciéndola y luego busca el ícono de descarga (una flecha hacia abajo) en la parte inferior de la pantalla del reproductor—es el segundo ícono.\\n\\nUna vez descargada, puedes acceder a tus pistas tocando el mosaico \"Descargas\" en la pantalla de inicio.';

  @override
  String get openBatterySettingsText => 'Visitar DontKillMyApp.com';

  @override
  String get dontKillMyAppUrl => 'https://dontkillmyapp.com';

  @override
  String get goToDonationPortalText => 'Ir al Portal de Donaciones';

  @override
  String get editStatsActionText => 'Editar Estadísticas';

  @override
  String get donateViaDonationFormText => 'Donar vía Formulario de Donación';

  @override
  String get donateViaPayPalText => 'Donar vía PayPal';

  @override
  String get donateViaBankTransferText => 'Donar vía Transferencia Bancaria';

  @override
  String get donationFormUrl => 'https://donate.meditofoundation.org';

  @override
  String get payPalDonationUrl => 'https://paypal.me/meditofoundation';

  @override
  String get bankTransferDetailsUrl =>
      'https://meditofoundation.org/about/bank-details';

  @override
  String get donationPortalUrl => 'https://bit.ly/3yFqVbM';

  @override
  String get contactFormBaseUrl => 'https://tally.so/r/wLGBaO';

  @override
  String get batteryOptimizationTitle =>
      'Tu dispositivo tiene optimización de batería adicional';

  @override
  String get batteryOptimizationDescription =>
      'Sigue los pasos y deshabilita las optimizaciones para permitir el funcionamiento suave de esta aplicación';

  @override
  String get autoStartTitle => 'Habilitar Inicio Automático';

  @override
  String get autoStartDescription =>
      'Sigue los pasos y habilita el inicio automático de esta aplicación';

  @override
  String get batteryOptimizationAlreadyDisabled =>
      'La optimización de batería ya está deshabilitada para Intronauts';

  @override
  String get donationRetentionTitle => 'Por Favor Reconsidera';

  @override
  String get donationRetentionMainMessage =>
      'Millones de personas dependen de Medito, y operamos únicamente con donaciones.';

  @override
  String get donationRetentionBenefitsHeading => 'Tu apoyo nos ayuda a:';

  @override
  String get donationRetentionBenefit1 =>
      'Agregar contenido de meditación nuevo regularmente';

  @override
  String get donationRetentionBenefit2 =>
      'Desarrollar nuevas características para mejorar tu experiencia';

  @override
  String get donationRetentionBenefit3 =>
      'Mantener Medito gratis y accesible para todos';

  @override
  String get donationRetentionFinancialMessage =>
      'Si estás experimentando dificultades financieras, lo entendemos. Pero si puedes continuar tu apoyo, incluso con una cantidad reducida, haría una diferencia significativa.';

  @override
  String get stayAsDonorButtonText => 'Permanecer como donante';

  @override
  String get continueToCancellationButtonText => 'Continuar a la cancelación';

  @override
  String get donationRetentionThankYouMessage =>
      '¡Gracias! Tu apoyo continuo significa el mundo para nosotros y ayuda a millones de personas a acceder a la meditación.';

  @override
  String get errorNetworkMessage => 'No se puede conectar al servidor';

  @override
  String get errorNoInternetMessage => 'Sin conexión a internet';

  @override
  String get errorTimeoutMessage => 'Tiempo de conexión agotado';

  @override
  String get errorHostLookupMessage =>
      'No se pudo conectar con los servidores de Intronauts. Revisa si tienes una VPN, un bloqueador de anuncios o un DNS privado activado.';

  @override
  String get errorConnectTimeoutMessage =>
      'Se agotó el tiempo de conexión con los servidores de Intronauts. Inténtalo de nuevo.';

  @override
  String get errorServerUnreachableMessage =>
      'No se pudo conectar con los servidores de Intronauts. Inténtalo más tarde.';

  @override
  String get errorUnauthorizedMessage =>
      'Sesión expirada, por favor inicia sesión de nuevo';

  @override
  String get errorNotFoundMessage => 'Contenido no encontrado';

  @override
  String get errorServerMessage =>
      'Error del servidor, por favor inténtalo más tarde';

  @override
  String get errorUnknownMessage =>
      'Algo salió mal, por favor inténtalo de nuevo';

  @override
  String get inactiveEmailError =>
      'Esta dirección de correo electrónico actualmente no puede recibir mensajes debido a restricciones del proveedor de correo electrónico o problemas de entrega. Por favor intenta usar una dirección de correo electrónico diferente.';

  @override
  String get enableDndDuringMeditation =>
      'Silenciar teléfono durante la meditación';

  @override
  String get zenMode => 'Modo Zen';

  @override
  String get zenModeEnabledMessage =>
      'Las estadísticas se ocultarán en toda la aplicación';

  @override
  String get zenModeOn => 'Activado';

  @override
  String get zenModeOff => 'Desactivado';

  @override
  String get zenModeOffDescription => 'Muestra tus estadísticas de práctica.';

  @override
  String get zenModeOnDescription =>
      'Oculta tus estadísticas de práctica en toda la app.';

  @override
  String get zenModeFootnote => 'Tu progreso se registra de todas formas.';

  @override
  String get dndOn => 'Activado';

  @override
  String get dndOff => 'Desactivado';

  @override
  String get dndOnDescription =>
      'Activa No molestar mientras se reproduce una sesión y lo desactiva al terminar. Las alarmas siguen sonando.';

  @override
  String get dndOffDescription =>
      'Deja las notificaciones de tu teléfono como están durante las sesiones.';

  @override
  String get dndFootnote =>
      'Requiere acceso a No molestar en Android. Intronauts solo lo cambia durante una sesión.';

  @override
  String get dndAccessTitle => 'Permitir acceso a No molestar';

  @override
  String get dndAccessBody =>
      'Para silenciar tu teléfono durante la meditación, dale a Intronauts acceso a No molestar. En la siguiente pantalla, busca Intronauts en la lista y activa el acceso. Luego vuelve a la app.';

  @override
  String get mindClear => 'Mente Clara';

  @override
  String get donateToMedito => 'Donar Ahora';

  @override
  String get currency => 'Moneda';

  @override
  String get custom => 'Cantidad Personalizada';

  @override
  String get payWithPaypal => 'Donar con PayPal';

  @override
  String get bankTransfer => 'Transferencia Bancaria';

  @override
  String get changeCurrency => 'Cambiar Moneda';

  @override
  String get chooseAmount => 'Elige una cantidad';

  @override
  String get otherPaymentMethods => 'Otros métodos de donación';

  @override
  String get donationSecurityMessage =>
      'Todas las donaciones se procesan de forma segura. Somos una organización sin fines de lucro registrada dedicada a hacer la meditación accesible para todos.';

  @override
  String get donationImpactTitle => 'Tu donación nos ayuda a:';

  @override
  String get donationImpactPoints =>
      '• Crear contenido de meditación gratuito nuevo\\n• Mantener la aplicación sin anuncios\\n• Hacer el bienestar mental accesible para todos\\n• Nos ayuda a mantener la meditación gratis para todos';

  @override
  String get donationSecurityInfo =>
      'No vendemos ni intercambiamos tu información con nadie.';

  @override
  String get foundationRegistrationInfo =>
      'Fundación Medito o en holandés, Stichting Medito es una organización sin fines de lucro registrada en los Países Bajos.';

  @override
  String get foundationContactInfo =>
      'KvK-nummer: 75284251 - RSIN: 860222627 - Email: hello@meditofoundation.org';

  @override
  String get redirectingToSecurePayment =>
      'Redirigiendo a una página de pago segura...';

  @override
  String get couldNotOpenDonationPage =>
      'No se pudo abrir la página de donación.';

  @override
  String get monthlyDonation => 'Mensual';

  @override
  String get singleDonation => 'Una vez';

  @override
  String get monthlyDonationImpact =>
      '£10/mes puede llevar meditación a cientos, ayudando a combatir la depresión y la ansiedad.';

  @override
  String get oneTimeDonationImpact =>
      'Tu donación apoya directamente recursos de atención plena gratuitos, trayendo paz a miles hoy.';

  @override
  String get donationSuccessful => '¡Donación Exitosa!';

  @override
  String get completePaymentInForm =>
      'Completa el pago en el formulario de abajo';

  @override
  String get pleaseCompletePayment =>
      'Por favor completa tu pago en el formulario seguro';

  @override
  String get processingDonation => 'Procesando tu donación...';

  @override
  String get thankYouForSupport => '¡Gracias por tu apoyo!';

  @override
  String get tapAmountToStart =>
      'Toca una cantidad arriba para comenzar tu donación';

  @override
  String get impactCardHelpMessage =>
      'Ayuda a millones en todo el mundo a acceder a meditación gratuita';

  @override
  String get impactCardTestimonial =>
      '\"Medito me ayudó a superar un período realmente oscuro en mi vida\" - Meditador de Medito';

  @override
  String get favorites => 'Favoritos';

  @override
  String get noFavoriteTracksYet => 'Aún no hay pistas favoritas';

  @override
  String get noFavoritePacksYet => 'Aún no hay paquetes favoritos';

  @override
  String get noFavoritesYet => 'Aún no hay favoritos';

  @override
  String get addItemsToFavoritesMessage =>
      'Agrega elementos a tus favoritos para verlos aquí';

  @override
  String get all => 'Todos';

  @override
  String get tracks => 'Pistas';

  @override
  String get packs => 'Paquetes';

  @override
  String get shopTitle => 'Tienda';

  @override
  String get emailExistsDialogTitle => 'Cuenta Existente Encontrada';

  @override
  String get emailExistsDialogMessage =>
      'Parece que has iniciado sesión con una dirección de correo electrónico antes. ¿Te gustaría iniciar sesión con tu dirección de correo electrónico otra vez?';

  @override
  String get emailExistsContinueNewAccount => 'Continuar';

  @override
  String get emailExistsSignInWithEmail =>
      'Iniciar sesión con Correo Electrónico';

  @override
  String get emailMismatchDialogTitle => 'Otro correo';

  @override
  String get emailMismatchDialogMessage =>
      'Este teléfono inició sesión antes con otra dirección de correo. Si esa es tu cuenta, vuelve atrás y usa ese correo. Si no, continúa para crear una cuenta nueva. Tu progreso actual se queda con el correo original.';

  @override
  String get emailMismatchStartNewAccount => 'Continuar';

  @override
  String get emailMismatchGoBack => 'Volver';

  @override
  String get analyticsTrackingTitle => 'Recolección de Datos';

  @override
  String get analyticsTrackingContent =>
      'Recopilamos datos de uso anónimos para ayudarnos a mejorar la aplicación. No se recopila información personal.';

  @override
  String get turnOffAnalyticsText => 'Desactivar Análisis';

  @override
  String get turnOnAnalyticsText => 'Activar Análisis';

  @override
  String get analyticsDisabledMessage =>
      'El seguimiento de análisis ha sido deshabilitado';

  @override
  String get analyticsEnabledMessage =>
      'El seguimiento de análisis ha sido habilitado';

  @override
  String get iosTrackingDialogTitle => 'Recolección de Datos';

  @override
  String get iosTrackingDialogContent =>
      'Esto deshabilitará el seguimiento de análisis en la aplicación. Ten en cuenta que también puedes controlar los permisos de seguimiento a nivel del sistema en tu Configuración de iOS bajo Privacidad y Seguridad > Seguimiento.';

  @override
  String get androidTrackingDialogContent =>
      'Esto deshabilitará el seguimiento de análisis en la aplicación. Podemos recopilar identificadores limitados (por ejemplo, ID de usuario y, cuando esté permitido, ID de dispositivo/publicidad) para medir el uso y mejorar las funciones.';

  @override
  String get iosTrackingDialogCancel => 'Cancelar';

  @override
  String get iosTrackingDialogDisable => 'Deshabilitar Seguimiento';

  @override
  String get newProductLabel => 'NUEVO';

  @override
  String get packsSectionHeader => 'Paquetes';

  @override
  String get tracksSectionHeader => 'Pistas';

  @override
  String get noResultsFound => 'No se encontraron resultados para tu búsqueda';

  @override
  String get consistencyScoreInfoTitle => 'Constancia';

  @override
  String get consistencyScoreInfoMessage =>
      'Tu puntuación de consistencia refleja qué tan seguido has meditado desde que empezaste. Los días recientes pesan más.';

  @override
  String get accountDeletionInitiated =>
      'Proceso de eliminación de cuenta iniciado. Por favor completa los pasos en tu navegador.';

  @override
  String get reportError => 'Reportar Error';

  @override
  String get errorReportedMessage => 'Gracias, tu reporte ha sido enviado.';

  @override
  String get language => 'Idioma';

  @override
  String get languageSubtitle => 'Cambiar idioma de la aplicación';

  @override
  String get selectLanguage => 'Seleccionar idioma';

  @override
  String get systemLanguage => 'Sistema';

  @override
  String get english => 'English';

  @override
  String get german => 'Deutsch';

  @override
  String get spanish => 'Español (beta)';

  @override
  String get reportTrack => 'Reportar Track';

  @override
  String get reportForThisTrack => 'Reportar para este track';

  @override
  String get reportAtCurrentPosition => 'Reportar en';

  @override
  String reportTrackDescription(String trackTitle) {
    return 'Reportar un problema con \"$trackTitle\"';
  }

  @override
  String get reportDialogQuestion => '¿Qué te gustaría reportar?';

  @override
  String get reportDialogHelpLink =>
      'Por favor, revisa la página de ayuda si tu problema ya ha sido resuelto';

  @override
  String get helpPage => 'Ayuda';

  @override
  String get storageReadError => 'Error al leer datos del almacenamiento local';

  @override
  String get accountInactiveError => 'La cuenta está inactiva';

  @override
  String get rateLimitError => 'Algo salió mal';

  @override
  String get backgroundSoundNone => 'Ninguno';

  @override
  String get customAmount => 'Cantidad Personalizada';

  @override
  String get debugInfoLabel => 'Información de depuración';

  @override
  String get writeBelowThisLine => '--- Escribe debajo de esta línea ---';

  @override
  String get fieldRequiredError => 'Campo requerido';

  @override
  String get invalidEmailError => 'Correo electrónico inválido.';

  @override
  String get invalidInputError => 'Entrada inválida';

  @override
  String get connectivityErrorMessage =>
      'Asegúrate de estar conectado a internet para usar Intronauts';

  @override
  String get timeoutErrorMessage =>
      '¡Ups! Parece que hubo un error. Si el problema persiste, cierra la aplicación e inténtalo de nuevo.';

  @override
  String get anErrorOccurredMessage =>
      'Ocurrió un error desconocido. O tenemos problemas o estás sin conexión.';

  @override
  String get reminderNotificationTitle => 'Un momento para tu práctica';

  @override
  String get reminderNotificationBody =>
      'Respira un momento y nota cómo estás.';

  @override
  String get helpLegalSection => 'Ayuda';

  @override
  String get supportCommunitySection => 'Apoyo y Comunidad';

  @override
  String get customizationSection => 'Personalización';

  @override
  String get addHomeScreenWidget => 'Añadir Widget a la Pantalla de Inicio';

  @override
  String get themeTitle => 'Tema';

  @override
  String get appIconTitle => 'Icono de la app';

  @override
  String get appIconDefault => 'Predeterminado';

  @override
  String get appIconNearBlack => 'Casi negro';

  @override
  String get appIconDusk => 'Crepúsculo';

  @override
  String get appIconPurple => 'Morado';

  @override
  String get appIconClassic => 'Clásico';

  @override
  String get appIconBlush => 'Rubor';

  @override
  String get appIconOcean => 'Océano';

  @override
  String get appIconForest => 'Bosque';

  @override
  String get appIconPink => 'Hora dorada';

  @override
  String get appIconChanged => 'Icono actualizado. Reiniciando…';

  @override
  String get systemTheme => 'Sistema';

  @override
  String get systemThemeDescription =>
      'Sigue la configuración de tu dispositivo';

  @override
  String get lightTheme => 'Claro';

  @override
  String get darkTheme => 'Oscuro';

  @override
  String get selectTheme => 'Seleccionar Tema';

  @override
  String get processing => 'Procesando...';

  @override
  String get thankYouForDonationMessage =>
      '¡Gracias por tu donación! Tu apoyo nos ayuda a continuar nuestra misión.';

  @override
  String get paymentCancelled => 'Pago cancelado';

  @override
  String get processingPayment => 'Procesando pago...';

  @override
  String get preparingDonation => 'Preparando donación...';

  @override
  String get thisMayTakeAMoment => 'Esto puede tomar un momento';

  @override
  String paymentSuccessMessage(String amount, String currency) {
    return '¡Pago exitoso! Gracias por tu donación de $amount $currency.';
  }

  @override
  String paymentFailedMessage(String paymentIntentId) {
    return 'El pago falló para el ID de intención de pago: $paymentIntentId';
  }

  @override
  String get paymentCancelledMessage => 'El pago fue cancelado.';

  @override
  String get newMessageFallback => 'Nuevo mensaje';

  @override
  String get viewAction => 'Ver';

  @override
  String get thankYouForYourSupport => 'Gracias por Tu Apoyo';

  @override
  String get donorSupportMessage =>
      'Dependemos de donantes como tú para seguir proporcionando mindfulness a todos.';

  @override
  String get donationInfoTitle => 'Por Qué Puedes Ver Esto';

  @override
  String get donationInfoMessage =>
      'A veces no sabemos cuándo alguien ha donado. Estamos buscando formas de mejorar esto. Puedes ocultar este mensaje por un tiempo si ya has donado.';

  @override
  String get hideForNow => 'Ya He Donado';

  @override
  String get donationAskHiddenMessage =>
      'Solicitud de donación oculta por 30 días';

  @override
  String get dailyReminders => 'Recordatorios Diarios';

  @override
  String get turnOnReminders => 'Activar recordatorios';

  @override
  String get reminderPromptDismissedMessage =>
      'Puedes activar o desactivar los recordatorios en Configuración';

  @override
  String get reminderDay1TitleVar1 => 'El cojín sigue aquí';

  @override
  String get reminderDay1BodyVar1 => 'Un minuto basta, cuando quieras.';

  @override
  String get reminderDay1TitleVar2 => 'Toma aire';

  @override
  String get reminderDay1BodyVar2 => 'Inhala despacio y suelta el aire.';

  @override
  String get reminderDay1TitleVar3 => 'Un momento para ti';

  @override
  String get reminderDay1BodyVar3 => 'Nota cómo te sientes, sin cambiar nada.';

  @override
  String get reminderDay1TitleVar4 => 'Haz espacio para la calma';

  @override
  String get reminderDay1BodyVar4 =>
      'Si quieres, siéntate un momento en silencio.';

  @override
  String get reminderDay1TitleVar5 => 'Una respiración a la vez';

  @override
  String get reminderDay1BodyVar5 => 'Empieza con una respiración, sin prisa.';

  @override
  String get reminderDay2TitleVar1 => 'Tu práctica te espera';

  @override
  String get reminderDay2BodyVar1 => 'Volver es la práctica.';

  @override
  String get reminderDay2TitleVar2 => 'Un momento de pausa';

  @override
  String get reminderDay2BodyVar2 =>
      'Hay una práctica breve para cuando tengas ganas.';

  @override
  String get reminderDay2TitleVar3 => 'Sigue tu respiración';

  @override
  String get reminderDay2BodyVar3 => 'Nota cómo entra y cómo sale el aire.';

  @override
  String get reminderDay2TitleVar4 => 'Un rato contigo';

  @override
  String get reminderDay2BodyVar4 => 'Unos minutos de silencio, a tu ritmo.';

  @override
  String get reminderDay2TitleVar5 => 'Llega como estás';

  @override
  String get reminderDay2BodyVar5 =>
      'No necesitas nada especial para sentarte.';

  @override
  String get reminderDay3TitleVar1 => 'Cualquier lugar sirve';

  @override
  String get reminderDay3BodyVar1 =>
      'Una silla, el cojín o la orilla de la cama: tú eliges.';

  @override
  String get reminderDay3TitleVar2 => 'Una pausa pequeña';

  @override
  String get reminderDay3BodyVar2 => 'Haz una pausa breve y respira.';

  @override
  String get reminderDay3TitleVar3 => 'Sin prisa';

  @override
  String get reminderDay3BodyVar3 =>
      'Puedes empezar con un minuto y ver cómo va.';

  @override
  String get reminderDay3TitleVar4 => 'Suelta los hombros';

  @override
  String get reminderDay3BodyVar4 =>
      'Siente el peso de tu cuerpo y respira con calma.';

  @override
  String get reminderDay3TitleVar5 => 'Aquí y ahora';

  @override
  String get reminderDay3BodyVar5 =>
      'Nota lo que hay en este momento, sin juzgar.';

  @override
  String get reminderDay4Title => 'Pasos pequeños';

  @override
  String get reminderDay4Body => 'Una práctica corta también es práctica.';

  @override
  String get reminderDay5Title => 'Un momento para volver';

  @override
  String get reminderDay5Body => 'Siéntate cuando quieras y mira qué hay.';

  @override
  String get reminderDay6Title => 'La puerta está abierta';

  @override
  String get reminderDay6Body =>
      'Puedes volver cuando quieras, sin pendientes.';

  @override
  String get reminderDay7Title => 'Toma un respiro';

  @override
  String get reminderDay7Body => 'Un momento a solas, en silencio, para ti.';

  @override
  String get reminderDay8Title => 'Empieza donde estás';

  @override
  String get reminderDay8Body =>
      'Una respiración consciente es un buen comienzo.';

  @override
  String get reminderDay9Title => 'Encuentra tu centro';

  @override
  String get reminderDay9Body =>
      'Pon atención a tu respiración por un momento.';

  @override
  String get reminderDay10Title => 'Escucha el silencio';

  @override
  String get reminderDay10Body =>
      'Cierra los ojos y nota los sonidos a tu alrededor.';

  @override
  String get reminderDay11Title => 'Una pausa amable';

  @override
  String get reminderDay11Body => 'Detente, respira y nota cómo te sientes.';

  @override
  String get reminderDay12Title => 'Un momento de calma';

  @override
  String get reminderDay12Body =>
      'Un rato en silencio te espera, cuando quieras.';

  @override
  String get reminderDay13Title => 'Con suavidad';

  @override
  String get reminderDay13Body =>
      'Siéntate unos minutos y deja que el cuerpo descanse.';

  @override
  String get reminderDay14Title => 'Aquí sigue tu espacio';

  @override
  String get reminderDay14Body => 'Tu práctica no se va a ningún lado.';

  @override
  String get reminderDay15Title => 'Pausamos los avisos';

  @override
  String get reminderDay15Body =>
      'Por ahora no te mandaremos más avisos. Tu práctica sigue aquí.';

  @override
  String get reminderDay30Title => 'Una invitación tranquila';

  @override
  String get reminderDay30Body =>
      'Si te nace sentarte un momento, aquí estamos.';

  @override
  String get repeatModeNormal => 'Normal';

  @override
  String get repeatModeOnce => 'Repetir una vez';

  @override
  String get repeatModeForever => 'Repetir siempre';

  @override
  String get repeatModeOff => 'Desactivado';

  @override
  String get repeatModeOffDescription => 'Se reproduce una vez y termina.';

  @override
  String get repeatModeOnceDescription => 'Se reproduce dos veces y termina.';

  @override
  String get repeatModeForeverDescription =>
      'Sigue sonando hasta que lo detengas.';

  @override
  String get addSession => 'Agregar sesión';

  @override
  String get deleteSessionTitle => 'Eliminar sesión';

  @override
  String get deleteSessionConfirmation =>
      '¿Quieres eliminar esta sesión de tu historial de práctica?';

  @override
  String get deleteSessionError => 'Error al eliminar la sesión.';

  @override
  String get date => 'Fecha';

  @override
  String get time => 'Hora';

  @override
  String get selectDate => 'Seleccionar fecha';

  @override
  String get singleDay => 'Un día';

  @override
  String get dateRange => 'Rango de fechas';

  @override
  String get startDate => 'Fecha de inicio';

  @override
  String get endDate => 'Fecha de fin';

  @override
  String get endDateBeforeStartError =>
      'La fecha de fin debe ser igual o posterior a la fecha de inicio';

  @override
  String get selectTime => 'Seleccionar hora';

  @override
  String get durationInMinutes => 'Duración (minutos)';

  @override
  String get minutes => 'Minutos';

  @override
  String get optional => 'Opcional';

  @override
  String get morningMeditation => 'Meditación matutina';

  @override
  String get afternoonMeditation => 'Meditación vespertina';

  @override
  String get eveningMeditation => 'Meditación de la tarde';

  @override
  String get nightMeditation => 'Meditación nocturna';

  @override
  String get add => 'Agregar';

  @override
  String get addedManually => 'Agregado manualmente';

  @override
  String get manuallyAddedSession => 'Sesión agregada manualmente';

  @override
  String get addSessionExplanation =>
      'Si has hecho una sesión de meditación fuera de la aplicación, puedes agregarla aquí para registrarla en tus estadísticas.';

  @override
  String get cannotAddFutureSession =>
      'No se pueden agregar sesiones en el futuro';

  @override
  String get completedAt => 'Completado a las';

  @override
  String get upNextTitle => 'Continuar';

  @override
  String upNextProgress(int completed, int total) {
    return '$completed de $total';
  }

  @override
  String upNextPackCompletedTitle(String packTitle) {
    return 'You finished $packTitle';
  }

  @override
  String upNextPackCompletedSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions complete',
      one: '1 session complete',
    );
    return '$_temp0';
  }

  @override
  String get upNextPackCompletedCta => 'Start the next pack';

  @override
  String upNextPackCompletedCtaNamed(String packTitle) {
    return 'Start $packTitle';
  }

  @override
  String get upNextPathCompletedTitle =>
      'Has terminado todos los paquetes de la serie';

  @override
  String get upNextPathCompletedSubtitle =>
      'Explora la biblioteca para encontrar lo siguiente.';

  @override
  String upNextNextPackPinnedSnack(String packTitle) {
    return '$packTitle está listo en Inicio';
  }

  @override
  String upNextSessionCount(int current, int total) {
    return 'Sesión $current de $total';
  }

  @override
  String get manageDefaults => 'Gestionar Predeterminados';

  @override
  String get defaults => 'Predeterminados';

  @override
  String get defaultGuideName => 'Guía Predeterminado';

  @override
  String get defaultDuration => 'Duración Predeterminada';

  @override
  String get defaultGuideNameCleared => 'Guía predeterminado eliminado';

  @override
  String get defaultDurationCleared => 'Duración predeterminada eliminada';

  @override
  String get notSet => 'Sin configurar';

  @override
  String get defaultsNote =>
      'Estos valores predeterminados se basan en tu última selección en cualquier pista. Inicio los usa para omitir la pantalla de selección cuando continúas un paquete.';

  @override
  String get session => 'sesión';

  @override
  String get sessions => 'sesiones';

  @override
  String get play => 'Reproducir';

  @override
  String get pause => 'Pausar';

  @override
  String get skipBackward10Seconds => 'Retroceder 10 segundos';

  @override
  String get skipForward10Seconds => 'Avanzar 10 segundos';

  @override
  String get repeat => 'Repetir';

  @override
  String get close => 'Cerrar';

  @override
  String get downloadAudio => 'Descargar audio';

  @override
  String get deleteDownload => 'Eliminar descarga';

  @override
  String get playbackSpeed => 'Velocidad de reproducción';

  @override
  String get speedReset => 'Restablecer';

  @override
  String get backgroundSoundsSection => 'Sonidos';

  @override
  String get reportIssue => 'Reportar problema';

  @override
  String get refresh => 'Actualizar';

  @override
  String get upNext => 'Continuar';

  @override
  String get dismiss => 'Cerrar';

  @override
  String get donationInfo => 'Información sobre donaciones';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get saveJournalEntry => 'Guardar entrada del diario';

  @override
  String get clearDefault => 'Borrar guía predeterminada';

  @override
  String get lockedContent => 'Bloqueado';

  @override
  String get yourPathExplainerText =>
      'Aprende a meditar minuto a minuto. Las sesiones se alargan a medida que aprendes.';

  @override
  String get yourPathExplainerSwipeHint =>
      'Desliza a la izquierda para omitir o abrir el paquete.';

  @override
  String get onboardingExperienceQuestion => '¿Has meditado antes?';

  @override
  String get onboardingExperienceSubtext =>
      'Esto nos ayuda a mostrarte el punto de partida correcto.';

  @override
  String get onboardingExperienceNever => 'Nunca lo he intentado';

  @override
  String get onboardingExperienceALittle => 'Un poco, de vez en cuando';

  @override
  String get onboardingExperienceRegular => 'Tengo una práctica regular';

  @override
  String get onboardingIntentQuestion => '¿Qué esperas obtener de Intronauts?';

  @override
  String get onboardingIntentSubtext =>
      'Elige la que más resuene contigo ahora mismo.';

  @override
  String get onboardingIntentLearn => 'Aprender a meditar correctamente';

  @override
  String get onboardingIntentHabit => 'Crear un hábito diario';

  @override
  String get onboardingIntentStress =>
      'Gestionar el estrés, el sueño o las emociones';

  @override
  String get onboardingStep1of2 => '1 de 2';

  @override
  String get onboardingStep2of2 => '2 de 2';

  @override
  String get onboardingAttributionQuestion => '¿Cómo conociste Intronauts?';

  @override
  String get onboardingAttributionSubtext =>
      'Esto nos ayuda a llegar a más personas que lo necesitan.';

  @override
  String get onboardingAttributionGoogleAd => 'Anuncio de Google';

  @override
  String get onboardingAttributionSocialAd => 'Anuncio de Instagram o Facebook';

  @override
  String get onboardingAttributionFriend => 'Me lo recomendó un amigo';

  @override
  String get onboardingAttributionTherapist =>
      'Terapeuta o profesional de la salud';

  @override
  String get onboardingAttributionAppStore => 'App Store';

  @override
  String get onboardingAttributionPlayStore => 'Play Store';

  @override
  String get onboardingAttributionOther => 'Otro';

  @override
  String get onboardingAttributionOtherLabel => '¿Otra cosa?';

  @override
  String get onboardingAttributionOtherHint => 'Cuéntanos dónde nos conociste';

  @override
  String get onboardingResultLearnHeading => 'Estás en el lugar correcto.';

  @override
  String get onboardingResultLearnBody =>
      'Empezaremos con solo 1 minuto e iremos avanzando. Sin experiencia necesaria, solo preséntate.';

  @override
  String get onboardingResultEaseInHeading => 'Qué bueno tenerte aquí.';

  @override
  String get onboardingResultEaseInBody =>
      'Te reintroduciremos con sesiones cortas que se complementan entre sí. Ve a tu propio ritmo.';

  @override
  String get onboardingResultPracticeHeading => 'Bienvenido a Intronauts.';

  @override
  String get onboardingResultPracticeBody =>
      'Tu Diario es un gran lugar para mantener tu práctica. Una nueva sesión te espera cada día.';

  @override
  String get onboardingResultCta => 'Empezar';

  @override
  String get addToFavorites => 'Agregar a favoritos';

  @override
  String get addedToFavorites => 'Añadido a Favoritos';

  @override
  String get removedFromFavorites => 'Quitado de Favoritos';

  @override
  String get removeFromFavorites => 'Quitar de favoritos';

  @override
  String get openPack => 'Abrir paquete';

  @override
  String get yourPathAllDone => 'Todas las sesiones completadas';

  @override
  String get connectionErrorTitle => 'No se pudo cargar el paywall';

  @override
  String get connectionErrorMessage =>
      'Por favor revisa tu conexión e inténtalo de nuevo.';

  @override
  String get tryAgainButton => 'Reintentar';

  @override
  String get closeButton => 'Cerrar';

  @override
  String get markAllComplete => 'Marcar todo como completado';

  @override
  String get markAllIncomplete => 'Marcar todo como no completado';

  @override
  String get markTrackComplete => 'Marcar como completado';

  @override
  String get markTrackIncomplete => 'Marcar como no completado';

  @override
  String get accountPromptTitle => 'Guarda tu progreso';

  @override
  String get accountPromptBody =>
      'Agrega tu correo para llevar tu historial de práctica a un teléfono nuevo.';

  @override
  String get accountPromptCta => 'Guardar mi progreso';

  @override
  String donateAmountPerMonth(String amount) {
    return 'Donar $amount/mes';
  }

  @override
  String get donateWithApplePayPrefix => 'Donar con';

  @override
  String get donateOtherAmount => 'Otra cantidad';

  @override
  String get donateMostPopular => 'Más popular';

  @override
  String get donateMonthlyDisclosure =>
      'Mensual, cancela cuando quieras. Pago seguro con Stripe.';

  @override
  String get tagSleep => 'Sueño';

  @override
  String get tagStress => 'Estrés';

  @override
  String get tagAnxiety => 'Ansiedad';

  @override
  String get tagLowMood => 'Ánimo bajo';

  @override
  String get tagFocus => 'Concentración';

  @override
  String get tagCalm => 'Calma';

  @override
  String get tagSelfCompassion => 'Autocompasión';

  @override
  String get tagGratitude => 'Gratitud';

  @override
  String get tagEmotions => 'Emociones difíciles';

  @override
  String get tagPain => 'Dolor';

  @override
  String get tagConfidence => 'Confianza';

  @override
  String get tagRelationships => 'Relaciones';

  @override
  String get tagGrief => 'Duelo';

  @override
  String get tagHabitBuilding => 'Crear el hábito';

  @override
  String get tagBreathing => 'Respiración';

  @override
  String get tagBodyScan => 'Escaneo corporal';

  @override
  String get tagLovingKindness => 'Bondad amorosa';

  @override
  String get tagOpenAwareness => 'Conciencia abierta';

  @override
  String get tagVisualization => 'Visualización';

  @override
  String get tagMantra => 'Mantra';

  @override
  String get tagWalking => 'Caminar';

  @override
  String get tagReflection => 'Reflexión';

  @override
  String get tagSound => 'Sonido';

  @override
  String get tagGuidedMeditation => 'Meditación guiada';

  @override
  String get tagTalk => 'Charlas';

  @override
  String get tagSleepStory => 'Cuentos para dormir';

  @override
  String get tagMusic => 'Música';

  @override
  String get tagNatureSounds => 'Sonidos de la naturaleza';

  @override
  String get tagCourseLesson => 'Lecciones del curso';

  @override
  String get tagBeginners => 'Para principiantes';

  @override
  String get tagExperienced => 'Con experiencia';

  @override
  String get tagTeensStudents => 'Adolescentes y estudiantes';

  @override
  String get tagTeachers => 'Docentes';

  @override
  String get tagWorkplace => 'Trabajo';

  @override
  String get tagKids => 'Niños';

  @override
  String get tagMorning => 'Mañana';

  @override
  String get tagEvening => 'Noche';

  @override
  String get tagSos => 'SOS';

  @override
  String get tagOnTheGo => 'En movimiento';

  @override
  String get tagCrisis => 'Tiempos de crisis';

  @override
  String get tagSpanish => 'Español';

  @override
  String get tagNoTracks => 'Aún no hay sesiones con esta etiqueta';

  @override
  String get sessionBells => 'Campanas de sesión';

  @override
  String get sessionBellsDescription =>
      'Una campana al principio, a la mitad y al final';

  @override
  String get upNextStartHere => 'Empieza aquí';

  @override
  String get removeFromHomeShort => 'Quitar';

  @override
  String get removeFromHome => 'Quitar de Inicio';

  @override
  String get removedFromHome => 'Quitado de Inicio.';

  @override
  String get packStart => 'Empezar';

  @override
  String get packContinue => 'Continuar';

  @override
  String get packAddedToHome =>
      'Añadido a Inicio para que retomes donde lo dejaste.';

  @override
  String get shopSubtitle =>
      'Cada compra ayuda a que Medito siga siendo gratis para todos.';

  @override
  String get shopAllCollection => 'Todo';

  @override
  String shopFromPrice(String price) {
    return 'Desde $price';
  }

  @override
  String get shopSoldOut => 'Agotado';

  @override
  String get shopAddToBag => 'Añadir a la bolsa';

  @override
  String get shopAddedToBag => 'Añadido a la bolsa';

  @override
  String get shopSelectSize => 'Elige una talla';

  @override
  String get shopColour => 'Color';

  @override
  String get shopSize => 'Talla';

  @override
  String get shopOption => 'Opción';

  @override
  String get shopBagTitle => 'Tu bolsa';

  @override
  String get shopBagEmpty => 'Tu bolsa está vacía';

  @override
  String get shopBagEmptyBody =>
      'Lo que añadas te esperará aquí hasta que estés listo.';

  @override
  String get shopBrowse => 'Explorar la tienda';

  @override
  String get shopSubtotal => 'Subtotal';

  @override
  String get shopShippingNote =>
      'El envío y los impuestos se calculan al pagar.';

  @override
  String get shopCheckout => 'Pagar';

  @override
  String get shopCheckoutPrompt => '¿Ya hiciste tu pedido?';

  @override
  String get shopClearBag => 'Vaciar bolsa';

  @override
  String get shopSupportNote =>
      'Medito es una organización sin ánimo de lucro. Cada compra apoya la meditación gratuita para todos.';

  @override
  String get shopLoadError => 'No pudimos cargar la tienda en este momento.';

  @override
  String get shopOpenInBrowser => 'Abrir en el navegador';

  @override
  String get shopRemoveItem => 'Quitar';

  @override
  String get shopIncreaseQuantity => 'Aumentar cantidad';

  @override
  String get shopDecreaseQuantity => 'Disminuir cantidad';

  @override
  String get shopViewBag => 'Ver bolsa';

  @override
  String get shopMoreDetails => 'Detalles';

  @override
  String shopBagItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artículos',
      one: '1 artículo',
    );
    return '$_temp0';
  }

  @override
  String get shopSeeAll => 'Ver todo';

  @override
  String get shopAddOnsTitle => 'Añade un detalle';

  @override
  String get shopSizeGuide => 'Guía de tallas';

  @override
  String get shopSizeChartNote =>
      'Medidas de la prenda en plano, del proveedor. Pueden variar hasta 5 cm, así que compáralas con una camiseta que tengas.';

  @override
  String get shopMeasureLength => 'Largo';

  @override
  String get shopMeasureWidth => 'Ancho';

  @override
  String get shopMeasureSleeve => 'Manga';

  @override
  String get shopInches => 'in';

  @override
  String get shopCentimetres => 'cm';

  @override
  String get timerTitle => 'Temporizador';

  @override
  String get timerModeStopwatch => 'Cronómetro';

  @override
  String get timerHoursLabel => 'Horas';

  @override
  String get timerMinutesLabel => 'Minutos';

  @override
  String get timerStopwatchCaption =>
      'El reloj cuenta desde cero, hasta 5 horas. Toca «Terminar» cuando acabes y se guarda tu sesión.';

  @override
  String get timerStart => 'Empezar';

  @override
  String get timerEndSession => 'Terminar';

  @override
  String get timerElapsed => 'transcurrido';

  @override
  String get timerTooShort =>
      'Las sesiones de menos de un minuto no se guardan';

  @override
  String timerHistoryTitle(String duration) {
    return 'Temporizador · $duration';
  }

  @override
  String timerPresetSemantics(int minutes) {
    return '$minutes minutos';
  }

  @override
  String get soundNeedsConnection =>
      'No descargado. Conéctate para reproducirlo';

  @override
  String get timerStopwatchTitle => 'Medita el tiempo que quieras';

  @override
  String get openTimer => 'Abrir temporizador';

  @override
  String get returnsHomeLabel => 'Has vuelto';

  @override
  String returnsHomeCaption(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'veces a tu práctica',
      one: 'vez a tu práctica',
    );
    return '$_temp0';
  }

  @override
  String get returnsLabel => 'Regresos';

  @override
  String get projectedReturnsLabel => 'Nuevo total de regresos';

  @override
  String returnsCompletion(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count veces',
      one: '1 vez',
    );
    return 'Has vuelto $_temp0';
  }

  @override
  String get returnedHeadline => 'Volviste.';

  @override
  String returnedAfterPause(int count) {
    return 'Pasaron $count días. No importa: regresar es justo lo que entrenamos.';
  }

  @override
  String practiceDaysThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return 'Esta semana estuviste aquí $_temp0';
  }

  @override
  String get viewPracticeStats => 'Ver estadísticas de práctica';

  @override
  String get dayBoundaryTitle => '¿Cuándo empieza tu día?';

  @override
  String get dayBoundaryDescription =>
      'Elige cuándo empieza tu día de práctica. Si meditas después de medianoche, puedes contar la sesión en el día anterior.';

  @override
  String get dayBoundaryNote =>
      'Si cambias esta hora, tus sesiones anteriores se agruparán según el nuevo inicio del día.';

  @override
  String get dayBoundaryMidnight => 'Medianoche (hora predeterminada)';

  @override
  String dayBoundaryHour(int hour) {
    return '$hour:00 a. m.';
  }

  @override
  String get dayBoundarySave => 'Guardar';

  @override
  String get timerBells => 'Campanas';

  @override
  String get timerStartBell => 'Al empezar';

  @override
  String get timerEndBell => 'Al terminar';

  @override
  String get timerBellRepeats => 'Veces que suena';

  @override
  String timerBellRepeatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count veces',
      one: '1 vez',
    );
    return '$_temp0';
  }

  @override
  String timerBellEvery(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Cada $minutes minutos',
      one: 'Cada 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get timerBellInterval => 'Campana cada…';

  @override
  String get timerBellsOff => 'Ninguna';

  @override
  String get timerRandomBells => 'Campanas al azar';

  @override
  String timerRandomBellCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count campanas',
      one: '1 campana',
    );
    return '$_temp0';
  }

  @override
  String get timerExtraTime => 'Tiempo extra';

  @override
  String get timerExtraTimeDescription =>
      'Cuando acabe el tiempo, el reloj sigue contando. Toca «Terminar» para acabar.';

  @override
  String timerExtraTimeElapsed(String time) {
    return 'Tiempo extra +$time';
  }

  @override
  String get timerBackgroundTitle => 'Pantalla';

  @override
  String get timerBackgroundAnimation => 'Animación';

  @override
  String get timerBackgroundImage => 'Degradados';

  @override
  String get timerBackgroundColor => 'Colores';

  @override
  String get timerBackgroundNone => 'Negro';

  @override
  String get timerBackgroundBreathing => 'Respiración';

  @override
  String get timerBackgroundWaves => 'Ondas';

  @override
  String get timerBackgroundParticles => 'Partículas';

  @override
  String get timerBackgroundSunrise => 'Amanecer';

  @override
  String get timerBackgroundMist => 'Bruma';

  @override
  String get timerBackgroundNight => 'Noche';

  @override
  String get timerBackgroundSlate => 'Pizarra';

  @override
  String get timerBackgroundForest => 'Bosque';

  @override
  String get timerBackgroundPlum => 'Ciruela';

  @override
  String get timerBackgroundOcean => 'Océano';

  @override
  String get timerBackgroundCream => 'Crema';

  @override
  String get timerBackgroundIce => 'Hielo';

  @override
  String get timerBackgroundRose => 'Rosa';

  @override
  String get timerBackgroundLavender => 'Lavanda';

  @override
  String timerExtraTimeCount(String time) {
    return '+$time';
  }

  @override
  String get timerSavedPresets => 'Tus temporizadores guardados';

  @override
  String get timerSavePreset => 'Guardar estos ajustes';

  @override
  String get timerPresetName => 'Nombre';

  @override
  String get timerPresetSave => 'Guardar';

  @override
  String get timerPresetCancel => 'Cancelar';

  @override
  String timerDeletePresetQuestion(String name) {
    return '¿Borrar «$name»?';
  }

  @override
  String get timerPresetDelete => 'Borrar';

  @override
  String get timerPresetLimit =>
      'Ya tienes 20 temporizadores. Borra uno para guardar otro.';

  @override
  String get timerPresetWriteError =>
      'No se pudo guardar el cambio. Intenta de nuevo.';

  @override
  String get timerStopError =>
      'No se pudo detener el temporizador. Intenta de nuevo.';

  @override
  String get bellSoundActual => 'Campana clásica';

  @override
  String get bellSoundTibetanBowl => 'Cuenco tibetano';

  @override
  String get bellSoundWoodBlock => 'Bloque de madera';

  @override
  String get bellSoundSmallBell => 'Campanilla';

  @override
  String get bellSoundSoftGong => 'Gong suave';

  @override
  String get bellSoundCrystalBowl => 'Cuenco de cristal';

  @override
  String get bellSoundTuningFork => 'Diapasón';

  @override
  String get bellSoundWindGong => 'Gong de viento';

  @override
  String get bellSoundFrameDrum => 'Tambor de marco';

  @override
  String get bellSoundHandpan => 'Handpan';

  @override
  String get bellSoundRainstick => 'Palo de lluvia';

  @override
  String get bellSoundTempleBell => 'Campana de templo';

  @override
  String get bellSoundLargeBowl => 'Cuenco grande';

  @override
  String get bellSoundTingsha => 'Címbalos tibetanos';

  @override
  String get bellSoundKalimba => 'Kalimba';

  @override
  String get bellSoundBambooFlute => 'Flauta de bambú';

  @override
  String get bellSoundWindChimes => 'Campanas de viento';

  @override
  String bellSoundSelection(String name) {
    return 'Sonido: $name';
  }

  @override
  String bellSoundPreview(String name) {
    return 'Escucha una muestra de $name';
  }

  @override
  String get timerExit => 'Salir';

  @override
  String get timerEndConfirmTitle => '¿Terminar la sesión?';

  @override
  String timerEndConfirmBody(int minutes) {
    return 'Llevas $minutes min.';
  }

  @override
  String get timerShortSessionWarning =>
      'Llevas menos de un minuto. Las sesiones de menos de un minuto no se guardan.';

  @override
  String get timerEndConfirmAction => 'Terminar';

  @override
  String get timerKeepMeditating => 'Seguir meditando';

  @override
  String get timerExitConfirmTitle => '¿Salir de la sesión?';

  @override
  String timerExitConfirmBody(int minutes) {
    return 'Llevas $minutes min. ¿Quieres guardarlos?';
  }

  @override
  String get timerSaveAndExit => 'Guardar y salir';

  @override
  String get timerExitWithoutSaving => 'Salir sin guardar';

  @override
  String get timerPaused => 'En pausa';

  @override
  String get timerPrepLabel => 'Prepárate';

  @override
  String timerTimeLeftSemantics(String form, String time) {
    String _temp0 = intl.Intl.selectLogic(form, {
      'one': 'Queda $time',
      'other': 'Quedan $time',
    });
    return '$_temp0';
  }

  @override
  String timerTimeElapsedSemantics(String time) {
    return 'Llevas $time';
  }

  @override
  String timerSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String timerSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String timerSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds segundos',
      one: '1 segundo',
    );
    return '$_temp0';
  }

  @override
  String timerSpokenTimeLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Quedan $minutes minutos',
      one: 'Queda 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String timerStageLabel(String stage, int index, int total) {
    return '$stage · parte $index de $total';
  }

  @override
  String get timerDone => 'Listo';

  @override
  String get timerHeadphonesPaused =>
      'Sesión en pausa: se desconectaron los audífonos';

  @override
  String get timerOtherAudioPaused =>
      'Sesión en pausa: otra app empezó a sonar';

  @override
  String get timerAlertsChannel => 'Avisos del temporizador';

  @override
  String get timerEndBackupChannel => 'Fin del temporizador';

  @override
  String get timerEndBackupTitle => 'Terminó tu meditación';

  @override
  String timerEndBackupBody(int minutes) {
    return 'Se cumplieron tus $minutes min.';
  }

  @override
  String get timerEndBackupSilentChannel =>
      'Fin del temporizador (solo vibración)';

  @override
  String get timerLaunchBusy =>
      'Ya tienes una sesión en curso. Termínala para empezar otra.';

  @override
  String get timerDndRuleName => 'Temporizador de meditación';

  @override
  String timerRecoveredSession(int minutes) {
    return 'Guardamos tu sesión de $minutes min.';
  }

  @override
  String get timerPrepTitle => 'Antes de empezar';

  @override
  String get timerPrepDescription =>
      'Una cuenta regresiva para acomodarte. No cuenta como tiempo meditado.';

  @override
  String get timerPrepOff => 'Sin espera';

  @override
  String timerPrepSecondsOption(int seconds) {
    return '$seconds s';
  }

  @override
  String timerPrepMinutesOption(int minutes) {
    return '$minutes min';
  }

  @override
  String get timerZeroHint => 'Elige al menos 1 minuto para empezar.';

  @override
  String get timerStartError =>
      'No se pudo iniciar el temporizador. Inténtalo de nuevo.';

  @override
  String statsBeforeSignIn(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sesiones',
      one: '1 sesión',
    );
    return 'En este teléfono, antes de entrar a tu cuenta: $_temp0, $minutes min.';
  }

  @override
  String get timerExitFailed => 'No se pudo salir. Inténtalo de nuevo.';

  @override
  String get timerVolumeZeroTitle => 'El volumen está en cero';

  @override
  String get timerVolumeZeroBody =>
      'No vas a oír las campanas. Sube el volumen de multimedia.';

  @override
  String get timerStartAnyway => 'Empezar así';

  @override
  String get timerExtraTimeBellHint =>
      'Prende la campana al terminar para saber cuándo acaba el tiempo.';

  @override
  String timerPresetAutoName(String duration, String bell) {
    return '$duration · $bell';
  }

  @override
  String get timerManagePresets => 'Editar guardados';

  @override
  String get timerPresetRename => 'Cambiar nombre';

  @override
  String get timerPresetUpdate => 'Guardar ajustes actuales';

  @override
  String get timerPresetUpdated => 'Se guardaron los cambios';

  @override
  String get timerPresetMoveUp => 'Subir';

  @override
  String get timerPresetMoveDown => 'Bajar';

  @override
  String timerPresetLoaded(String name) {
    return 'Listo: «$name». Toca Empezar cuando quieras.';
  }

  @override
  String timerPresetOptions(String name) {
    return 'Opciones de «$name»';
  }

  @override
  String get timerBellsSummaryNone => 'Sin campanas';

  @override
  String get timerSummaryStart => 'al empezar';

  @override
  String get timerSummaryEnd => 'al terminar';

  @override
  String timerSummaryInterval(int minutes) {
    return 'cada $minutes min';
  }

  @override
  String timerSummaryRandom(int count) {
    return '$count al azar';
  }

  @override
  String get timerSummaryVibration => 'vibración';

  @override
  String get timerBellOutputTitle => 'Cómo te avisan';

  @override
  String get timerBellOutputSound => 'Sonido';

  @override
  String get timerBellOutputVibration => 'Solo vibración';

  @override
  String get timerBellOutputBoth => 'Sonido y vibración';

  @override
  String get timerBellOutputVibrationHint =>
      'Útil si meditas junto a otras personas. Algunos teléfonos no vibran con la pantalla bloqueada.';

  @override
  String get timerSpokenCues => 'Decir el tiempo que queda';

  @override
  String get timerSpokenCuesDescription =>
      'Una voz avisa cuando quedan 10, 5 y 1 minutos.';

  @override
  String get timerStagesTitle => 'Sesión por partes';

  @override
  String get timerStagesDescription =>
      'Por ejemplo: sentado, caminando, sentado. Cada parte empieza con su campana.';

  @override
  String get timerStageSit => 'Sentado';

  @override
  String get timerStageWalk => 'Caminando';

  @override
  String get timerStageRest => 'Descanso';

  @override
  String get timerStageAdd => 'Agregar parte';

  @override
  String get timerStageRemove => 'Quitar parte';

  @override
  String timerStagesTotal(String duration) {
    return 'Total: $duration';
  }

  @override
  String get timerStageLimit => 'Puedes tener hasta 6 partes.';

  @override
  String get timerStageMinus => 'Un minuto menos';

  @override
  String get timerStagePlus => 'Un minuto más';

  @override
  String timerHoursWheelLabel(int value) {
    return 'Horas: $value';
  }

  @override
  String timerMinutesWheelLabel(int value) {
    return 'Minutos: $value';
  }

  @override
  String timerCompletedTitle(String duration) {
    return 'Meditaste $duration';
  }

  @override
  String get timerSaveNote => 'Guardar nota';

  @override
  String get timerRepeat => 'Repetir';

  @override
  String get timerNoteHint => '¿Qué notaste en tu práctica?';

  @override
  String get timerNoteSaved => 'Nota guardada';

  @override
  String get timerNoteError =>
      'No se pudo guardar tu nota. Inténtalo de nuevo.';

  @override
  String get timerClosingFallback => 'Gracias por darte este tiempo.';

  @override
  String get timerHealthCardTitle => 'Guarda tus minutos en Salud';

  @override
  String get timerHealthCardBody =>
      'Tus sesiones se guardan como minutos de atención plena. Solo escribimos; nunca leemos tus datos.';

  @override
  String get timerHealthCardEnable => 'Activar';

  @override
  String get timerHealthCardLater => 'Ahora no';

  @override
  String get timerSettingsSection => 'Temporizador';

  @override
  String get timerMixWithOthersTitle => 'Música de otras apps';

  @override
  String get timerMixWithOthersSubtitle =>
      'Deja sonar la música de otras apps mientras usas el temporizador.';

  @override
  String get timerKeepScreenOnTitle => 'Pantalla encendida';

  @override
  String get timerKeepScreenOnSubtitle =>
      'La pantalla no se apaga mientras usas el temporizador.';

  @override
  String get mindfulnessBellsTitle => 'Campanas durante el día';

  @override
  String get mindfulnessBellsSubtitle =>
      'Un aviso suave para hacer una pausa y respirar.';

  @override
  String mindfulnessBellsFrom(String time) {
    return 'Desde las $time';
  }

  @override
  String mindfulnessBellsUntil(String time) {
    return 'Hasta las $time';
  }

  @override
  String mindfulnessBellsEvery(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Cada $hours horas',
      one: 'Cada hora',
    );
    return '$_temp0';
  }

  @override
  String get mindfulnessBellNotificationTitle => 'Campana de atención';

  @override
  String get mindfulnessBellNotificationBody => 'Haz una pausa y respira.';

  @override
  String get mindfulnessBellsPermissionNeeded =>
      'Activa las notificaciones para recibir las campanas.';

  @override
  String timerShortcutMinutes(int minutes) {
    return 'Temporizador de $minutes min';
  }

  @override
  String get timerShortcutLast => 'Repetir último temporizador';

  @override
  String get timerHousePracticesTitle => 'Prácticas de la casa';

  @override
  String get mantraCounterTitle => 'Contador de mantras';

  @override
  String get mantraCounterHint =>
      'Toca en cualquier parte de la pantalla para contar.';

  @override
  String mantraCounterBeads(int count, int total) {
    return '$count de $total';
  }

  @override
  String mantraCounterRounds(int rounds) {
    String _temp0 = intl.Intl.pluralLogic(
      rounds,
      locale: localeName,
      other: '$rounds vueltas',
      one: '1 vuelta',
      zero: 'Aún sin vueltas',
    );
    return '$_temp0';
  }

  @override
  String get mantraCounterTapAction => 'Contar';

  @override
  String get mantraCounterMenu => 'Opciones del contador';

  @override
  String get mantraCounterReset => 'Empezar de cero';

  @override
  String get mantraCounterResetConfirm =>
      '¿Empezar la cuenta de cero? Tu total no cambia.';

  @override
  String get mantraTotalSwitch => 'Llevar mi total';

  @override
  String mantraTotalValue(int total) {
    return 'Total: $total';
  }

  @override
  String get mantraTotalAdd => 'Sumar cuentas';

  @override
  String get mantraTotalAddHint => 'Cuentas hechas fuera de la app';

  @override
  String get mantraTotalAddConfirm => 'Sumar';

  @override
  String get mantraTotalClear => 'Borrar mi total';

  @override
  String get mantraTotalClearConfirm =>
      '¿Borrar tu total? No se puede deshacer.';

  @override
  String get mantraPrivacyNote =>
      'Tus cuentas se guardan solo en este teléfono.';

  @override
  String get reminderActionSit3 => 'Sentarme 3 min';

  @override
  String get reminderActionNotToday => 'Hoy no';

  @override
  String get timerSessionNounDefault => 'sesión';

  @override
  String timerSavedSessionNoun(String noun, int minutes) {
    return 'Guardamos tu $noun de $minutes min.';
  }

  @override
  String get settingsTimerOnlyTitle => 'Solo el temporizador';

  @override
  String get settingsTimerOnlyOpen => 'Abrir la app en el temporizador';

  @override
  String get settingsTimerOnlySkipEnd => 'Saltar la pantalla final';

  @override
  String get settingsExportPractice => 'Exportar mi práctica';

  @override
  String get settingsExportPracticeSubtitle =>
      'Archivo CSV con las sesiones guardadas en este teléfono.';

  @override
  String get exportCsvHeader => 'fecha,hora,tipo,minutos,contenido,origen';

  @override
  String get exportKindTimer => 'temporizador';

  @override
  String get exportKindGuided => 'guiada';

  @override
  String get exportKindManual => 'manual';

  @override
  String get exportSourceAccount => 'cuenta';

  @override
  String get exportSourceDevice => 'este teléfono';

  @override
  String get exportEmpty => 'Aún no hay sesiones para exportar.';

  @override
  String get exportFailed => 'No se pudo crear el archivo. Inténtalo de nuevo.';

  @override
  String get exportShareSubject => 'Mi práctica';

  @override
  String get timerNoteConflict =>
      'Ya guardaste otra nota para esta sesión. Tu texto sigue aquí para que lo copies.';

  @override
  String get timerNoteUnconfirmed =>
      'No pudimos confirmar tu nota. Intenta de nuevo.';

  @override
  String get shareStory => 'Historia';

  @override
  String get shareSquare => 'Cuadrado';

  @override
  String get shareShowMeditationName => 'Mostrar nombre de la meditación';

  @override
  String get shareUnavailable => 'No se pudo compartir la imagen.';

  @override
  String get shareQuoteMidnight => 'Medianoche';

  @override
  String get shareQuoteIndigo => 'Índigo';

  @override
  String get shareQuoteOcean => 'Océano';

  @override
  String get shareQuoteForest => 'Bosque';

  @override
  String get shareQuoteSunset => 'Atardecer';

  @override
  String get shareQuoteRose => 'Rosa';

  @override
  String get shareQuoteCream => 'Crema';

  @override
  String get shareQuoteSlate => 'Pizarra';

  @override
  String shareQuoteBackground(String palette) {
    return 'Fondo $palette';
  }

  @override
  String shareQuoteAttribution(String author) {
    return '— $author';
  }

  @override
  String get shareBrand => 'Intronauts';

  @override
  String get milestoneNotNow => 'Ahora no';

  @override
  String milestoneStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '¡Llevas $days días seguidos!',
      one: '¡Llevas 1 día seguido!',
    );
    return '$_temp0';
  }

  @override
  String milestoneSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¡$count sesiones de práctica!',
      one: '¡1 sesión de práctica!',
    );
    return '$_temp0';
  }

  @override
  String milestoneJourney(String journey) {
    return 'Terminaste «$journey»';
  }

  @override
  String shareMeditatedMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Meditaste $minutes minutos',
      one: 'Meditaste 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String shareStatsTotals(int minutes, int sessions, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sesiones',
      one: '1 sesión',
    );
    String _temp2 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días seguidos',
      one: '1 día seguido',
    );
    return '$_temp0 · $_temp1 · $_temp2';
  }

  @override
  String shareRecapYear(int year) {
    return 'Tu año en Intronauts $year';
  }

  @override
  String shareApproximateMinutes(int minutes) {
    return '$minutes aprox.';
  }

  @override
  String shareRecapMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Meditaste $minutes minutos este año',
      one: 'Meditaste 1 minuto este año',
    );
    return '$_temp0';
  }

  @override
  String shareRecapSessions(int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sesiones',
      one: '1 sesión',
    );
    return '$_temp0';
  }

  @override
  String shareRecapActiveDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Practicaste $days días',
      one: 'Practicaste 1 día',
    );
    return '$_temp0';
  }

  @override
  String shareRecapLongestStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Tu racha más larga: $days días',
      one: 'Tu racha más larga: 1 día',
    );
    return '$_temp0';
  }

  @override
  String recapTitle(int year) {
    return 'Tu año en Intronauts $year';
  }

  @override
  String recapStatsTitle(int year) {
    return 'Tu año $year';
  }

  @override
  String get recapHide => 'Ocultar';

  @override
  String recapMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return 'Meditaste $_temp0 este año';
  }

  @override
  String recapApproxMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes (aprox.) minutos',
      one: '1 (aprox.) minuto',
    );
    return 'Meditaste $_temp0 este año';
  }

  @override
  String recapActiveDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'Practicaste $_temp0';
  }

  @override
  String recapLongestStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return 'Tu racha más larga: $_temp0';
  }

  @override
  String recapSessions(int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sesiones de práctica',
      one: '1 sesión de práctica',
    );
    return '$_temp0';
  }

  @override
  String get recapFavorite => 'Tu meditación favorita';

  @override
  String get recapActiveMonth => 'Tu mes más activo';

  @override
  String recapProportions(int guided, int timer, int other) {
    return 'Guiadas $guided% · Temporizador $timer% · Otras $other%';
  }

  @override
  String recapProgress(int slide, int total) {
    return 'Diapositiva $slide de $total';
  }

  @override
  String get recapPrevious => 'Anterior';

  @override
  String get communitySectionTitle => 'Comunidad';

  @override
  String get communityCalendarTitle => 'Calendario de enseñanzas';

  @override
  String get communityCalendarSubtitle => 'Eventos de todas las sanghas';

  @override
  String get communityNewsTitle => 'Comunicados';

  @override
  String get communityNewsSubtitle => 'Avisos para la comunidad';

  @override
  String get communityTextsTitle => 'Textos y oraciones';

  @override
  String get communityTextsSubtitle => 'Para leer, practicar e imprimir';

  @override
  String get communityDonate => 'Donar';

  @override
  String get communityDonateThanks => 'Gracias por tu donativo.';

  @override
  String get communityFilterAll => 'Todas';

  @override
  String get communityGeneral => 'General';

  @override
  String get communityCancelled => 'Cancelado';

  @override
  String get communityJoinOnline => 'Unirse en línea';

  @override
  String get communityUpcoming => 'Próximos eventos';

  @override
  String get communityNoEventsDay => 'No hay eventos este día.';

  @override
  String get communityNoUpcoming => 'No hay eventos próximos.';

  @override
  String get communityNoNews => 'Todavía no hay comunicados.';

  @override
  String get communityLoadMore => 'Cargar más';

  @override
  String get communityLoadMoreFailed =>
      'No se pudieron cargar más. Toca para reintentar.';

  @override
  String get communityNoTexts => 'Todavía no hay textos.';

  @override
  String get communityShowTibetan => 'Tibetano';

  @override
  String get communityShowPhonetics => 'Fonética';

  @override
  String get communityShowTranslation => 'Traducción';

  @override
  String get communityGuidedPractices => 'Prácticas guiadas';

  @override
  String get communityPrint => 'Imprimir';

  @override
  String get communityPrintHint =>
      'Se abre en tu navegador para imprimirlo o guardarlo como PDF.';

  @override
  String get communityIncludePhonetics => 'Incluir fonética';

  @override
  String get communityIncludeTibetan => 'Incluir tibetano';

  @override
  String get communityIncludeTranslation => 'Incluir traducción';

  @override
  String get communityPrintOpen => 'Abrir para imprimir';

  @override
  String get communityPrintError =>
      'No se pudo preparar la versión para imprimir. Inténtalo de nuevo.';

  @override
  String get communityLinkError => 'No se pudo abrir el enlace.';

  @override
  String get communityNewsExpired => 'Este comunicado ya venció.';

  @override
  String get socialEntryTitle => 'Comunidad';

  @override
  String get socialEntrySubtitle => 'Muro, grupos, preguntas y más';

  @override
  String get socialEntryNews => 'Hay novedades';

  @override
  String get socialHubTitle => 'Comunidad';

  @override
  String get socialWallTitle => 'Muro';

  @override
  String get socialWallSubtitle => 'Lo que comparte la comunidad';

  @override
  String get socialGroupsTitle => 'Grupos';

  @override
  String get socialGroupsSubtitle => 'Chats de cursos y sanghas';

  @override
  String get socialSessionsTitle => 'Meditar juntos';

  @override
  String get socialSessionsSubtitle =>
      'Sesiones a la misma hora con la comunidad';

  @override
  String get socialQuestionsTitle => 'Preguntas';

  @override
  String get socialQuestionsSubtitle => 'Pregunta y el equipo te responde';

  @override
  String get socialIntentionsTitle => 'Intenciones y dedicaciones';

  @override
  String get socialIntentionsSubtitle =>
      'Acompaña a otras personas en su práctica';

  @override
  String get socialProfileTitle => 'Mi perfil de comunidad';

  @override
  String get socialProfileSubtitleUnregistered =>
      'Elige tu nombre para participar';

  @override
  String get socialComingSoon => 'Esta sección estará disponible pronto.';

  @override
  String get socialNameSetupTitle => 'Tu nombre en la comunidad';

  @override
  String get socialNameSetupIntro =>
      'Para leer y escribir en la comunidad, regístrate una sola vez.';

  @override
  String get socialNameLabel => 'Nombre completo';

  @override
  String get socialNameNotice =>
      'Tu nombre se mostrará a los demás miembros. Usa tu nombre real.';

  @override
  String get socialEntryCodeLabel => 'Código de entrada';

  @override
  String get socialEntryCodeHint => 'Te lo da el equipo de tu comunidad';

  @override
  String get socialRulesTitle => 'Normas de la comunidad';

  @override
  String get socialAcceptRules => 'Acepto las normas';

  @override
  String get socialRegister => 'Entrar a la comunidad';

  @override
  String get socialRenameTitle => 'Cambiar mi nombre';

  @override
  String get socialRenameSave => 'Guardar nombre';

  @override
  String get socialRenameNotice =>
      'Solo puedes cambiar tu nombre una vez cada 30 días.';

  @override
  String get socialNameProblemLength => 'Escribe entre 2 y 60 caracteres.';

  @override
  String get socialNameProblemCharacters =>
      'Usa solo letras, espacios, puntos, apóstrofos y guiones.';

  @override
  String get socialNameProblemWords =>
      'Escribe tu nombre y al menos un apellido.';

  @override
  String get socialErrorMuted =>
      'Por ahora no puedes escribir en la comunidad.';

  @override
  String get socialErrorBanned => 'Ya no puedes participar en esta comunidad.';

  @override
  String get socialErrorNotGroupMember => 'No eres parte de este grupo.';

  @override
  String get socialErrorNotAllowed => 'No tienes permiso para hacer esto.';

  @override
  String get socialErrorOwnContent =>
      'No puedes reportar lo que tú escribiste.';

  @override
  String get socialErrorNotFound => 'Esto ya no está disponible.';

  @override
  String get socialErrorPostGone => 'Esta publicación ya no está disponible.';

  @override
  String get socialErrorNameRequired =>
      'Primero elige tu nombre para la comunidad.';

  @override
  String get socialErrorRulesRequired => 'Para continuar, acepta las normas.';

  @override
  String get socialErrorNameLocked =>
      'Tu nombre fue fijado por moderación. Escribe al equipo.';

  @override
  String get socialErrorNameChangeTooSoon =>
      'Solo puedes cambiar tu nombre una vez cada 30 días.';

  @override
  String get socialErrorClosed => 'Esto ya está cerrado.';

  @override
  String get socialErrorNameInvalid =>
      'Ese nombre no es válido. Escribe tu nombre y apellido con letras.';

  @override
  String get socialErrorNameNotAllowed =>
      'Ese nombre no está permitido. Usa tu nombre real.';

  @override
  String get socialErrorInvalidCode => 'El código no es correcto.';

  @override
  String get socialErrorBlockedWord =>
      'Tu texto tiene palabras que esta comunidad no permite.';

  @override
  String get socialErrorRateLimited =>
      'Lo intentaste muchas veces seguidas. Espera un poco.';

  @override
  String socialErrorRateLimitedMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return 'Lo intentaste muchas veces seguidas. Inténtalo en $_temp0.';
  }

  @override
  String get socialErrorGeneric => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get socialLoadError => 'No se pudo cargar.';

  @override
  String get socialTryAgain => 'Reintentar';

  @override
  String get socialLoadMore => 'Cargar más';

  @override
  String get socialLoadMoreFailed =>
      'No se pudieron cargar más. Toca para reintentar.';

  @override
  String get socialWallEmpty =>
      'Todavía no hay publicaciones. Comparte algo con la comunidad.';

  @override
  String get socialComposePostTitle => 'Nueva publicación';

  @override
  String get socialComposePostHint =>
      '¿Qué quieres compartir con la comunidad?';

  @override
  String get socialPublish => 'Publicar';

  @override
  String get socialThanks => 'Gracias';

  @override
  String socialThanksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas dieron las gracias',
      one: '1 persona dio las gracias',
      zero: 'Nadie ha dado las gracias',
    );
    return '$_temp0';
  }

  @override
  String socialCommentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comentarios',
      one: '1 comentario',
      zero: 'Sin comentarios',
    );
    return '$_temp0';
  }

  @override
  String get socialPostTitle => 'Publicación';

  @override
  String get socialCommentsTitle => 'Comentarios';

  @override
  String get socialCommentHint => 'Escribe un comentario';

  @override
  String get socialSend => 'Enviar';

  @override
  String get socialNoComments => 'Todavía no hay comentarios.';

  @override
  String get socialStaffBadge => 'Equipo';

  @override
  String get socialVerifiedBadge => 'Nombre verificado';

  @override
  String get socialMenuTooltip => 'Más opciones';

  @override
  String get socialReport => 'Reportar';

  @override
  String get socialBlock => 'Bloquear a esta persona';

  @override
  String get socialDelete => 'Eliminar';

  @override
  String get socialDeleteConfirmTitle => '¿Eliminar?';

  @override
  String get socialDeleteConfirmBody => 'Se borrará para siempre.';

  @override
  String get socialCancel => 'Cancelar';

  @override
  String get socialDeleted => 'Se eliminó.';

  @override
  String socialBlockConfirmTitle(String name) {
    return '¿Bloquear a $name?';
  }

  @override
  String get socialBlockConfirmBody =>
      'Dejarás de ver sus publicaciones, comentarios, intenciones y preguntas con nombre. En los chats sus mensajes se verán ocultos. No le avisaremos.';

  @override
  String get socialBlockConfirm => 'Bloquear';

  @override
  String socialBlocked(String name) {
    return 'Bloqueaste a $name.';
  }

  @override
  String get socialUnblock => 'Desbloquear';

  @override
  String socialUnblocked(String name) {
    return 'Desbloqueaste a $name.';
  }

  @override
  String get socialReportTitle => 'Reportar';

  @override
  String get socialReportIntro =>
      '¿Qué pasa con esto? El equipo de moderación lo revisará.';

  @override
  String get socialReportReasonSpam => 'Spam o publicidad';

  @override
  String get socialReportReasonAbuse => 'Ofensivo o abusivo';

  @override
  String get socialReportReasonImpersonation =>
      'Se hace pasar por otra persona';

  @override
  String get socialReportReasonSensitive => 'Información personal o delicada';

  @override
  String get socialReportReasonOther => 'Otro motivo';

  @override
  String get socialReportNoteHint => 'Agrega un detalle (opcional)';

  @override
  String get socialReportSend => 'Enviar reporte';

  @override
  String get socialReported => 'Gracias. El equipo de moderación lo revisará.';

  @override
  String get socialPendingNotSent => 'No se pudo enviar.';

  @override
  String get socialPendingExpired =>
      'Ya no se puede reintentar. Copia tu texto si quieres volver a escribirlo.';

  @override
  String get socialRetry => 'Reintentar';

  @override
  String get socialDiscard => 'Descartar';

  @override
  String get socialCopyText => 'Copiar texto';

  @override
  String get socialCopied => 'Texto copiado.';

  @override
  String get socialSentPending =>
      'No se pudo enviar. Quedó guardado para reintentar.';

  @override
  String get socialReplayDeleted => 'Eso ya lo habías eliminado.';

  @override
  String get socialIntentionsTab => 'Intenciones';

  @override
  String get socialDedicationsTab => 'Dedicaciones';

  @override
  String get socialMyIntentions => 'Mis intenciones';

  @override
  String get socialIntentionsEmpty => 'Todavía no hay intenciones.';

  @override
  String get socialDedicationsEmpty => 'Todavía no hay dedicaciones.';

  @override
  String get socialMyIntentionsEmpty => 'Todavía no has compartido ninguna.';

  @override
  String get socialComposeIntentionTitle => 'Nueva intención o dedicación';

  @override
  String get socialKindIntention => 'Intención';

  @override
  String get socialKindDedication => 'Dedicación';

  @override
  String get socialIntentionHint => 'Escribe tu intención o dedicación';

  @override
  String get socialPublishAnonymously => 'Publicar sin mi nombre';

  @override
  String get socialAnonymousNote =>
      'El equipo de moderación sí puede ver quién la escribió.';

  @override
  String get socialAnonymousAuthor => 'Sin nombre';

  @override
  String get socialAccompany => 'Acompañar';

  @override
  String get socialAccompanying => 'Acompañando';

  @override
  String socialAccompanyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas acompañan',
      one: '1 persona acompaña',
      zero: 'Nadie acompaña todavía',
    );
    return '$_temp0';
  }

  @override
  String get socialQuestionsAnsweredTab => 'Respondidas';

  @override
  String get socialQuestionsMineTab => 'Mis preguntas';

  @override
  String get socialQuestionsEmpty => 'Todavía no hay preguntas respondidas.';

  @override
  String get socialMyQuestionsEmpty => 'Todavía no has hecho preguntas.';

  @override
  String get socialAskQuestion => 'Hacer una pregunta';

  @override
  String get socialAskQuestionTitle => 'Nueva pregunta';

  @override
  String get socialQuestionHint => 'Escribe tu pregunta para el equipo';

  @override
  String get socialQuestionMinLength => 'Escribe al menos 10 caracteres.';

  @override
  String get socialAsk => 'Enviar pregunta';

  @override
  String get socialShareModeTitle => 'Si el equipo la responde:';

  @override
  String get socialSharePublicAnonymous => 'Publicarla sin mi nombre';

  @override
  String get socialSharePublicAnonymousHelp =>
      'El equipo puede decidir publicar tu pregunta y su respuesta, sin tu nombre. Solo el equipo que responde puede ver quién la escribió.';

  @override
  String get socialSharePublicNamed => 'Publicarla con mi nombre';

  @override
  String get socialSharePublicNamedHelp =>
      'El equipo puede decidir publicar tu pregunta y su respuesta, con tu nombre.';

  @override
  String get socialSharePrivate => 'Solo para mí';

  @override
  String get socialSharePrivateHelp =>
      'Solo tú y el equipo que responde la verán. Nunca se publica.';

  @override
  String get socialQuestionPrivacyNote =>
      'Hasta que el equipo la responda, solo tú y el equipo que responde pueden verla.';

  @override
  String get socialQuestionPending => 'Pendiente';

  @override
  String get socialQuestionAnswered => 'Respondida';

  @override
  String get socialQuestionDeclined => 'No se respondió';

  @override
  String get socialQuestionPublished => 'Publicada';

  @override
  String get socialAnswerLabel => 'Respuesta';

  @override
  String get socialDeclineNoteLabel => 'Nota del equipo';

  @override
  String socialMemberCode(String code) {
    return 'Tu código de miembro: $code';
  }

  @override
  String get socialMemberCodeHelp =>
      'Solo lo ven tú y el equipo. Sirve para que te identifiquen.';

  @override
  String get socialVerified => 'Nombre verificado por el equipo';

  @override
  String socialCanChangeNameOn(String date) {
    return 'Podrás cambiar tu nombre a partir del $date.';
  }

  @override
  String get socialBlockedPeople => 'Personas bloqueadas';

  @override
  String get socialNoBlockedPeople => 'No has bloqueado a nadie.';

  @override
  String get socialLeave => 'Salir de la comunidad';

  @override
  String get socialLeaveConfirmTitle => '¿Salir de la comunidad?';

  @override
  String get socialLeaveConfirmBody =>
      'Se borrará todo lo que escribiste: publicaciones, comentarios, intenciones y preguntas. Tus mensajes en los chats quedarán como mensajes eliminados. Esto no se puede deshacer.';

  @override
  String get socialLeaveConfirm => 'Salir y borrar';

  @override
  String get socialLeft => 'Saliste de la comunidad.';

  @override
  String socialMutedBanner(String date) {
    return 'Por moderación, no puedes escribir hasta el $date. Sí puedes leer.';
  }

  @override
  String get socialMutedBannerNoDate =>
      'Por moderación, por ahora no puedes escribir. Sí puedes leer.';

  @override
  String get socialBannedTitle => 'No puedes participar en esta comunidad.';

  @override
  String get socialBannedBody =>
      'El equipo de moderación cerró tu acceso. Si crees que es un error, escribe al equipo.';

  @override
  String get socialChatsVisibleNotice =>
      'El equipo de moderación puede leer los chats de grupo.';

  @override
  String get socialLiveSessionsEmpty => 'No hay sesiones programadas.';

  @override
  String get socialLiveSessionsIntro =>
      'Medita a la misma hora que la comunidad. Al empezar la sesión, tu temporizador se abre solo.';

  @override
  String socialLiveSessionWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas esperando',
      one: '1 persona esperando',
    );
    return '$_temp0';
  }

  @override
  String socialLiveSessionSitting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas meditando',
      one: '1 persona meditando',
    );
    return '$_temp0';
  }

  @override
  String socialLiveSessionMeditated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Meditaron juntas $count personas',
      one: 'Meditó 1 persona',
    );
    return '$_temp0';
  }

  @override
  String socialLiveSessionStartsIn(String time) {
    return 'Empieza en $time';
  }

  @override
  String socialLiveSessionStartedAgo(int minutes) {
    return 'La sesión empezó hace $minutes min';
  }

  @override
  String get socialLiveSessionJustStarted => 'La sesión acaba de empezar';

  @override
  String get socialLiveSessionJoinNow => 'Unirme ahora';

  @override
  String get socialLiveSessionCancelled => 'La sesión se canceló';

  @override
  String get socialLiveSessionEnded => 'La sesión ya terminó.';

  @override
  String get socialLiveSessionEnding => 'La sesión está por terminar.';

  @override
  String get socialLiveSessionNotOpen =>
      'La sala abre 15 minutos antes de empezar.';

  @override
  String socialLiveSessionMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get socialLiveSessionPhaseLive => 'En curso';

  @override
  String get socialLiveSessionPhaseLobby => 'Sala abierta';

  @override
  String get socialLiveSessionPreparing => 'Preparando la sesión…';

  @override
  String get socialLiveSessionLobbyHint =>
      'Quédate en esta pantalla. Tu temporizador se abre solo y todas las personas empiezan al mismo tiempo.';

  @override
  String get socialLiveSessionStartFailed =>
      'No se pudo empezar la sesión. Intenta de nuevo.';

  @override
  String get socialLiveSessionConnectionLost => 'Sin conexión. Reintentando…';

  @override
  String get socialLiveSessionBack => 'Volver';

  @override
  String get socialLiveGroupsEmpty => 'Todavía no hay grupos.';

  @override
  String get socialLiveGroupMine => 'Mis grupos';

  @override
  String get socialLiveGroupOthers => 'Otros grupos';

  @override
  String get socialLiveGroupJoin => 'Unirme';

  @override
  String get socialLiveGroupJoined => 'Te uniste al grupo.';

  @override
  String get socialLiveGroupLeave => 'Salir del grupo';

  @override
  String get socialLiveGroupLeaveConfirmTitle => '¿Salir del grupo?';

  @override
  String get socialLiveGroupLeaveConfirmBody =>
      'Ya no verás este chat. Los mensajes que escribiste se quedan en el grupo.';

  @override
  String get socialLiveGroupLeaveConfirm => 'Salir';

  @override
  String get socialLiveGroupLeft => 'Saliste del grupo.';

  @override
  String get socialLiveGroupCodeTitle => 'Código del grupo';

  @override
  String get socialLiveGroupCodeBody =>
      'Este grupo pide un código. Escribe el que te dio el equipo.';

  @override
  String get socialLiveGroupCodeHint => 'Código';

  @override
  String get socialLiveGroupNeedsCode => 'Con código';

  @override
  String get socialLiveGroupKindCourse => 'Curso';

  @override
  String get socialLiveGroupKindSangha => 'Sangha';

  @override
  String socialLiveGroupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String socialLiveGroupUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensajes sin leer',
      one: '1 mensaje sin leer',
    );
    return '$_temp0';
  }

  @override
  String get socialLiveChatEmpty =>
      'Todavía no hay mensajes. Escribe el primero.';

  @override
  String get socialLiveChatHint => 'Escribe un mensaje';

  @override
  String get socialLiveChatSend => 'Enviar';

  @override
  String get socialLiveChatSending => 'Enviando…';

  @override
  String get socialLiveChatRemoved => 'Mensaje retirado por moderación.';

  @override
  String get socialLiveChatDeleted => 'Mensaje eliminado.';

  @override
  String get socialLiveChatBlocked => 'Mensaje de una persona que bloqueaste.';

  @override
  String get socialLiveChatLoadOlder => 'Ver mensajes anteriores';

  @override
  String get socialLiveChatLoadOlderFailed =>
      'No se pudieron cargar los mensajes anteriores. Toca para reintentar.';

  @override
  String get socialLiveChatReconnecting => 'Sin conexión. Reintentando…';

  @override
  String get socialLiveChatLoadFailed =>
      'No se pudo cargar el chat. Reintentando…';

  @override
  String get socialLiveChatMessageActions => 'Opciones del mensaje';

  @override
  String get homeLayoutReorderHint =>
      'Mantén presionado un elemento y arrástralo para ordenarlo a tu gusto';

  @override
  String get announcementUnavailable =>
      'Este comunicado ya no está disponible.';

  @override
  String get announcementOpenFailed =>
      'No se pudo abrir el comunicado. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get moreTab => 'Más';

  @override
  String get moreTabTitle => 'Más';

  @override
  String get moreSectionPractice => 'Práctica y comunidad';

  @override
  String get moreSectionAccount => 'Cuenta';

  @override
  String get moreSectionSupport => 'Ayuda y legal';

  @override
  String get moreSadhanasTitle => 'Sadhanas y textos';

  @override
  String get moreSadhanasSubtitle => 'Textos de estudio y oraciones';

  @override
  String get moreSanghasTitle => 'Sanghas y comunidad';

  @override
  String get moreSanghasSubtitle => 'Grupos, sesiones y comunidad';

  @override
  String get moreEmailLinkTitle => 'Vincular correo / Recuperar cuenta';

  @override
  String get moreEmailLinkSubtitle =>
      'Conserva tu práctica y recupérala en otro dispositivo';

  @override
  String moreEmailLinkedSubtitle(String email) {
    return 'Vinculado: $email';
  }

  @override
  String get moreVoluntarySupportTitle => 'Donativos voluntarios';

  @override
  String get moreVoluntarySupportSubtitle =>
      'Apoyo voluntario para la organización';

  @override
  String get moreHelpContactTitle => 'Ayuda y contacto';

  @override
  String get moreHelpContactSubtitle => 'Soporte general y canales de contacto';

  @override
  String get morePrivacyTermsTitle => 'Privacidad y términos';

  @override
  String get morePrivacyTermsSubtitle =>
      'Aviso de privacidad y términos de uso';

  @override
  String get moreSettingsSubtitle =>
      'Preferencias, recordatorios y opciones del dispositivo';

  @override
  String get pausedMembershipTitle => 'Acceso de alumno pausado';

  @override
  String get pausedMembershipBody =>
      'Tu acceso de alumno está pausado. Comunícate con la coordinación de tu sangha para revisar tu estatus.';

  @override
  String get pausedMembershipContactsTitle => 'Coordinación de tu sangha';

  @override
  String get pausedMembershipPublicToolsTitle =>
      'Herramientas abiertas disponibles';

  @override
  String get pausedMembershipOpenTimer => 'Temporizador de meditación';

  @override
  String get pausedMembershipOpenCalendar => 'Calendario público';

  @override
  String get pausedMembershipOpenSadhanas => 'Sadhanas y textos';

  @override
  String get pausedMembershipContactCoordinator => 'Coordinación';

  @override
  String get emailLinkTitle => 'Vincular correo o recuperar cuenta';

  @override
  String get emailLinkIntro =>
      'Escribe tu correo electrónico. Te enviaremos un código de un solo uso para vincular este dispositivo o recuperar tu cuenta.';

  @override
  String get emailLinkEmailLabel => 'Correo electrónico';

  @override
  String get emailLinkEmailHint => 'nombre@ejemplo.com';

  @override
  String get emailLinkSendCode => 'Enviar código';

  @override
  String emailLinkCodeSent(String email) {
    return 'Enviamos un código de verificación a $email.';
  }

  @override
  String get emailLinkCodeLabel => 'Código de verificación';

  @override
  String get emailLinkCodeHint => 'Código de 6 dígitos';

  @override
  String get emailLinkConfirm => 'Confirmar código';

  @override
  String get emailLinkChangeEmail => 'Usar otro correo';

  @override
  String get emailLinkSuccess => 'Tu correo quedó vinculado.';

  @override
  String get emailLinkSuccessRecovered =>
      'Cuenta recuperada. Actualizando tu información…';

  @override
  String get emailLinkErrorInvalidEmail =>
      'Escribe un correo electrónico válido.';

  @override
  String get emailLinkErrorInvalidCode => 'El código no es válido o ya expiró.';

  @override
  String get emailLinkErrorMergeBlocked =>
      'Este dispositivo ya tiene contenido o historial activo que no puede combinarse automáticamente. Escribe a soporte para recibir ayuda.';

  @override
  String get emailLinkErrorRateLimited =>
      'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.';

  @override
  String get emailLinkErrorGeneric =>
      'No pudimos completar este paso. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get casaTibetOnboardingWelcomeTitle => 'Bienvenido a Casa Tíbet';

  @override
  String get casaTibetOnboardingWelcomeBody =>
      'Un espacio sereno para acompañar tu práctica diaria de meditación, tus enseñanzas y tu comunidad.';

  @override
  String get casaTibetOnboardingToolsTitle =>
      'Herramientas abiertas para tu práctica';

  @override
  String get casaTibetOnboardingToolsBody =>
      'Todo lo esencial para sentarte y estudiar está disponible desde el primer día.';

  @override
  String get casaTibetOnboardingToolTimerTitle => 'Temporizador contemplativo';

  @override
  String get casaTibetOnboardingToolTimerDesc =>
      'Campanas, preparación y contador de mantras.';

  @override
  String get casaTibetOnboardingToolCalendarTitle => 'Calendario de enseñanzas';

  @override
  String get casaTibetOnboardingToolCalendarDesc =>
      'Consulta clases, pláticas y actividades de la comunidad.';

  @override
  String get casaTibetOnboardingToolSadhanasTitle => 'Sadhanas y textos';

  @override
  String get casaTibetOnboardingToolSadhanasDesc =>
      'Lee textos de práctica con calma y tipografía ajustable.';

  @override
  String get casaTibetOnboardingRemindersTitle => 'Recordatorios opcionales';

  @override
  String get casaTibetOnboardingRemindersBody =>
      'Si deseas, podemos enviarte un aviso suave para tu momento de práctica. Puedes cambiarlo o desactivarlo cuando quieras en Ajustes.';

  @override
  String get casaTibetOnboardingEnableReminders => 'Activar recordatorios';

  @override
  String get casaTibetOnboardingSkipReminders => 'Ahora no, comenzar';

  @override
  String get casaTibetOnboardingContinue => 'Continuar';

  @override
  String get policyViewerTitle => 'Privacidad y términos';

  @override
  String get policyTabPrivacy => 'Privacidad';

  @override
  String get policyTabTerms => 'Términos';

  @override
  String get policyOfflineNotice =>
      'Mostrando el resumen local porque no se pudo cargar el documento publicado más reciente.';

  @override
  String get policyFallbackPrivacyTitle => 'Aviso de privacidad';

  @override
  String get policyFallbackPrivacyBody =>
      'Tus registros de meditación, notas y preferencias de cuenta se tratan como datos personales sensibles y pertenecen exclusivamente a esta instalación. Puedes solicitar la eliminación de tu cuenta en cualquier momento desde Ajustes o en la página pública de borrado web.';

  @override
  String get policyFallbackTermsTitle => 'Términos de uso';

  @override
  String get policyFallbackTermsBody =>
      'Esta aplicación acompaña la práctica personal y el estudio en comunidad. Las herramientas abiertas están disponibles libremente y los espacios comunitarios siguen normas compartidas de respeto y cuidado.';

  @override
  String get policyRetry => 'Reintentar';

  @override
  String policyVersionLabel(int version) {
    return 'Versión $version';
  }

  @override
  String get helpContactTitle => 'Ayuda y contacto';

  @override
  String get helpContactIntro =>
      'Si tienes dudas sobre la aplicación, tu cuenta o tu sangha, escribe a nuestro equipo de soporte.';

  @override
  String get helpContactEmailLabel => 'Soporte general';

  @override
  String get helpContactSendEmail => 'Escribir por correo';

  @override
  String get helpContactAccountSection => 'Cuenta y privacidad';

  @override
  String get helpContactVersionLabel => 'Versión de la app';

  @override
  String get contextualDonationTitle => 'Apoyo voluntario';

  @override
  String get contextualDonationHeading => 'Generosidad (dana)';

  @override
  String contextualDonationBody(String brandName) {
    return 'Si deseas sostener las enseñanzas, actividades y labor comunitaria de $brandName, puedes hacer un donativo completamente voluntario en nuestro sitio externo.';
  }

  @override
  String get contextualDonationNote =>
      'Cada aportación es una expresión libre de generosidad hacia la organización.';

  @override
  String get contextualDonationOpenButton => 'Ir a la página de apoyo';

  @override
  String get contextualDonationNotConfigured =>
      'Por ahora no hay una página de apoyo configurada.';

  @override
  String get webDeletionCodeMenuTitle => 'Código para borrado web';

  @override
  String get generateWebDeletionCode => 'Generar código para borrado web';

  @override
  String get webDeletionCodeDialogTitle => 'Código para borrado web';

  @override
  String webDeletionCodeDialogBody(int minutes) {
    return 'Usa este código temporal en la página pública de borrado de cuenta. Caduca en $minutes minutos.';
  }

  @override
  String get webDeletionCodeCopy => 'Copiar código';

  @override
  String get webDeletionCodeCopied => 'Código copiado al portapapeles';

  @override
  String get webDeletionCodeFailed =>
      'No se pudo generar el código en este momento. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get modularCustomizeParts => 'Personalizar partes';

  @override
  String get modularSheetTitle => 'Personalizar partes';

  @override
  String get modularPresetFull => 'Completa';

  @override
  String get modularPresetPracticeOnly => 'Solo práctica';

  @override
  String get modularSavePreset => 'Guardar configuración';

  @override
  String get modularPresetNameHint => 'Nombre de esta configuración';

  @override
  String get modularPresetSaved => 'Configuración guardada';

  @override
  String get modularVariantFull => 'Completa';

  @override
  String get modularVariantShort => 'Corta';

  @override
  String get modularVariantSilence => 'Silencio';

  @override
  String get modularVariantSkip => 'Saltar';

  @override
  String get modularGroupPreliminaries => 'Preliminares';

  @override
  String get modularGroupPractice => 'Práctica principal';

  @override
  String get modularGroupDedication => 'Dedicatoria';

  @override
  String get modularGroupOther => 'Bloques de la práctica';

  @override
  String get modularEntitlementNotice =>
      'Personalizar partes y pausas requiere membresía activa. Puedes empezar la meditación completa recomendada sin costo.';

  @override
  String get modularRememberLastChoice => 'Recordar mi última elección';

  @override
  String get bardoTitle => 'Plegarias del Bardo';

  @override
  String get bardoSubtitle =>
      'Dedicación de mérito para seres queridos y mascotas en transición';

  @override
  String get bardoEmpty =>
      'No hay plegarias del Bardo activas en este momento.';

  @override
  String get bardoAddButton => 'Agregar plegaria';

  @override
  String get bardoCreateTitle => 'Nueva plegaria del Bardo';

  @override
  String get bardoSubjectPerson => 'Persona';

  @override
  String get bardoSubjectPet => 'Mascota';

  @override
  String get bardoNameLabel => 'Nombre';

  @override
  String get bardoRelationLabel => 'Relación o nota (opcional)';

  @override
  String get bardoDeathDateLabel => 'Fecha de fallecimiento';

  @override
  String get bardoDeathTimeLabel => 'Hora de fallecimiento (opcional)';

  @override
  String get bardoSaveButton => 'Publicar plegaria';

  @override
  String get bardoErrorFutureDate =>
      'La fecha y hora no pueden estar en el futuro.';

  @override
  String get bardoErrorInvalidTime =>
      'Esa hora local no existe en la fecha elegida.';

  @override
  String get bardoStageImmediate => 'Primeros 45 minutos';

  @override
  String get bardoStageUnconscious => 'Días 1 a 3 — Transición inicial';

  @override
  String bardoStageCycle(int cycle, int day) {
    return 'Ciclo $cycle de 7 · Día $day de 52';
  }

  @override
  String get bardoTransitionDayBadge => 'Día de cambio de ciclo';

  @override
  String bardoMeritCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meditaciones dedicadas',
      one: '1 meditación dedicada',
      zero: 'Aún sin dedicaciones',
    );
    return '$_temp0';
  }

  @override
  String get bardoDedicateButton => 'Dedicar mérito';

  @override
  String get bardoDedicatedDone => 'Mérito dedicado';

  @override
  String get bardoEndScreenTitle => 'Dedicar el mérito de esta práctica';

  @override
  String get bardoEndScreenSubtitle =>
      'Toca una vez para dedicar tu sesión a alguien en el Bardo.';

  @override
  String get moreJourneysTitle => 'Rutas guiadas';

  @override
  String get moreJourneysSubtitle =>
      'Programas paso a paso para profundizar tu práctica';

  @override
  String get moreJournalTitle => 'Diario de práctica';

  @override
  String get moreJournalSubtitle => 'Notas privadas de meditación y sueños';

  @override
  String get moreAttentionTitle => 'Chequeo de atención';

  @override
  String get moreAttentionSubtitle =>
      'Registra un instante breve de claridad y presencia';

  @override
  String get moreMembershipTitle => 'Membresía';

  @override
  String get moreMembershipSubtitle =>
      'Desbloquea meditaciones armables y toda la biblioteca';

  @override
  String get moreMembershipActiveSubtitle => 'Membresía activa';

  @override
  String get paywallTitle => 'Membresía Intronauts';

  @override
  String get paywallHeadline => 'Profundiza tu práctica a tu ritmo';

  @override
  String get paywallSubtitle =>
      'Accede a meditaciones armables personalizadas, programas guiados y grabaciones exclusivas.';

  @override
  String get paywallBenefitModular =>
      'Personaliza partes, silencios y presets en meditaciones armables';

  @override
  String get paywallBenefitJourneys =>
      'Acceso completo a rutas guiadas y biblioteca de miembros';

  @override
  String get paywallBenefitSync =>
      'Respalda tus configuraciones y progreso entre dispositivos';

  @override
  String get paywallActiveTitle => 'Tu membresía está activa';

  @override
  String get paywallActiveBody =>
      'Gracias por sostener este espacio. Ya tienes acceso completo.';

  @override
  String get paywallCtaSubscribe => 'Continuar con este plan';

  @override
  String get paywallRestoreButton => 'Restaurar compras';

  @override
  String get paywallRestoring => 'Buscando compras anteriores...';

  @override
  String get paywallRestoreSuccess => 'Membresía restaurada correctamente.';

  @override
  String get paywallRestoreNone =>
      'No encontramos compras activas para restaurar.';

  @override
  String get paywallPurchaseSuccess =>
      'Membresía activada. Actualizando acceso...';

  @override
  String get paywallPurchaseCancelled => 'Compra cancelada.';

  @override
  String get paywallPurchasePending =>
      'Tu compra está en proceso. Se activará en cuanto la tienda la confirme.';

  @override
  String get paywallPurchaseError =>
      'No pudimos completar la compra. Inténtalo de nuevo.';

  @override
  String get paywallNoPlans => 'No hay planes disponibles en este momento.';

  @override
  String get paywallSandboxNotice =>
      'Modo prueba (sandbox): no se realizará ningún cargo real.';

  @override
  String get paywallLegalNote =>
      'La suscripción se renueva automáticamente salvo que la canceles desde los ajustes de tu tienda.';

  @override
  String get paywallTermsLink => 'Términos y privacidad';

  @override
  String get journeysTitle => 'Rutas guiadas';

  @override
  String get journeysEmptyTitle => 'Aún no hay rutas disponibles';

  @override
  String get journeysEmptyBody =>
      'Cuando tu organización publique programas guiados aparecerán aquí.';

  @override
  String get journeysEnrollButton => 'Comenzar ruta';

  @override
  String get journeysEnrolledBadge => 'En curso';

  @override
  String get journeysCompletedBadge => 'Completada';

  @override
  String get journeysStepCompleteButton => 'Marcar paso completado';

  @override
  String get journeysStepCompletedLabel => 'Completado';

  @override
  String get journeysOpenPracticeButton => 'Abrir práctica';

  @override
  String journeysProgressLabel(int completed, int total) {
    return '$completed de $total pasos completados';
  }

  @override
  String get journeysLoadError => 'No pudimos cargar las rutas guiadas.';

  @override
  String get journalTitle => 'Diario de práctica';

  @override
  String get journalNewEntry => 'Nueva nota';

  @override
  String get journalEditEntry => 'Editar nota';

  @override
  String get journalEmptyTitle => 'Tu diario está vacío';

  @override
  String get journalEmptyBody =>
      'Guarda reflexiones breves después de meditar o registra notas de sueños en privado.';

  @override
  String get journalEntryTitleLabel => 'Título (opcional)';

  @override
  String get journalEntryBodyLabel => 'Reflexión o nota';

  @override
  String get journalEntryTypePractice => 'Práctica';

  @override
  String get journalEntryTypeDream => 'Sueño';

  @override
  String get journalEntryTypeReflection => 'Reflexión';

  @override
  String get journalSaveButton => 'Guardar nota';

  @override
  String get journalSavedToast => 'Nota guardada en tu diario.';

  @override
  String get journalLoadError => 'No pudimos cargar tu diario de práctica.';

  @override
  String journalSummaryTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas',
      one: '1 entrada',
      zero: 'Sin entradas',
    );
    return '$_temp0';
  }

  @override
  String get attentionTitle => 'Chequeo de atención';

  @override
  String get attentionPrompt => '¿Cómo está tu atención en este instante?';

  @override
  String get attentionClarityLabel => 'Claridad y presencia';

  @override
  String get attentionLevelLow => 'Dispersa';

  @override
  String get attentionLevelMedium => 'Presente';

  @override
  String get attentionLevelHigh => 'Muy clara';

  @override
  String get attentionNoteLabel => 'Nota breve (opcional)';

  @override
  String get attentionNoteHint =>
      'Ej. respiración tranquila, mente inquieta...';

  @override
  String get attentionSubmitButton => 'Registrar chequeo';

  @override
  String get attentionSubmittedToast => 'Chequeo registrado.';

  @override
  String get attentionHistoryTitle => 'Chequeos recientes';

  @override
  String get attentionHistoryEmpty => 'Aún no registras chequeos de atención.';

  @override
  String get attentionLoadError => 'No pudimos cargar los chequeos.';

  @override
  String get settingsHealthTitle => 'Salud (Apple Health / Health Connect)';

  @override
  String get settingsHealthSubtitle =>
      'Sincroniza tus minutos de meditación con la app de salud del dispositivo';

  @override
  String get moreDreamYogaTitle => 'Yoga de los Sueños';

  @override
  String get moreDreamYogaSubtitle =>
      'Diario onírico, conciencia diurna y ritual nocturno';

  @override
  String get dreamYogaTitle => 'Yoga de los Sueños';

  @override
  String get dreamYogaUnavailable =>
      'Yoga de los Sueños no está disponible para esta cuenta en este momento.';

  @override
  String get dreamYogaLaunchUnavailable =>
      'Este recordatorio de Yoga de los Sueños ya no está activo o disponible.';

  @override
  String get dreamYogaSettingsTooltip => 'Ajustes de Yoga de los Sueños';

  @override
  String get dreamYogaTabWake => 'Despertar';

  @override
  String get dreamYogaTabDaytime => 'Día';

  @override
  String get dreamYogaTabNight => 'Noche';

  @override
  String get dreamYogaTabPatterns => 'Patrones';

  @override
  String get dreamYogaHeroWakeTitle =>
      'Despertar — Registra tu sueño antes de moverte';

  @override
  String get dreamYogaHeroWakeBody =>
      'Quédate inmóvil unas respiraciones y anota imágenes, sensaciones o signos oníricos mientras siguen frescos.';

  @override
  String get dreamYogaHeroWakeCta => 'Registrar sueño';

  @override
  String get dreamYogaHeroDaytimeTitle =>
      'Día — Memoria prospectiva y naturaleza ilusoria';

  @override
  String get dreamYogaHeroDaytimeBody =>
      'Haz pausas durante el día para reconocer tus 4 objetivos y notar la naturaleza ilusoria de la experiencia.';

  @override
  String get dreamYogaHeroDaytimeCta => 'Ir a práctica diurna';

  @override
  String get dreamYogaHeroNightTitle => 'Noche — Prepara tu ritual nocturno';

  @override
  String get dreamYogaHeroNightBody =>
      'Acomoda tu postura del león durmiente, visualiza claridad en la garganta y lleva una intención lúcida serena al descanso.';

  @override
  String get dreamYogaHeroNightCta => 'Iniciar ritual nocturno';

  @override
  String get dreamYogaRecordDreamCta => 'Registrar sueño';

  @override
  String get dreamYogaLoadError =>
      'No pudimos cargar Yoga de los Sueños en este momento.';

  @override
  String get dreamYogaEmptyJournalTitle => 'Tu diario onírico está vacío';

  @override
  String get dreamYogaEmptyJournalBody =>
      'Anota aunque sea un fragmento breve o registra «Sin recuerdo» cada mañana para fortalecer tu memoria onírica.';

  @override
  String get dreamYogaUntitledEntry => 'Sueño sin título';

  @override
  String get dreamYogaFilterAll => 'Todos';

  @override
  String get dreamYogaFilterLucidityLabel => 'Lucidez';

  @override
  String get dreamYogaFilterCategoryLabel => 'Signo onírico';

  @override
  String get dreamYogaLocalAudioBadge => 'Nota de voz local';

  @override
  String get dreamYogaLoadMore => 'Cargar más';

  @override
  String get dreamYogaDeleteEntryTooltip => 'Eliminar registro de sueño';

  @override
  String get dreamYogaDeleteConfirmTitle => '¿Eliminar este sueño?';

  @override
  String get dreamYogaDeleteConfirmBody =>
      'Se eliminará de forma permanente este registro y cualquier nota de voz local asociada en este dispositivo.';

  @override
  String get dreamYogaDeleteConfirmAction => 'Eliminar';

  @override
  String get dreamYogaEntryDeleted => 'Registro de sueño eliminado.';

  @override
  String get dreamYogaDeleteError =>
      'No pudimos eliminar este registro. Tu nota local se conservó.';

  @override
  String get dreamYogaSessionSyncing =>
      'Confirmando tu sesión de cuenta. Intenta en un momento.';

  @override
  String get dreamYogaRecallNone => 'Sin recuerdo';

  @override
  String get dreamYogaRecallFragment => 'Fragmento';

  @override
  String get dreamYogaRecallPartial => 'Parcial';

  @override
  String get dreamYogaRecallVivid => 'Vívido';

  @override
  String get dreamYogaLucidityNonLucid => 'No lúcido';

  @override
  String get dreamYogaLucidityPreLucid => 'Semi-lúcido';

  @override
  String get dreamYogaLucidityLucid => 'Lúcido';

  @override
  String get dreamYogaLucidityClearLight => 'Luz clara';

  @override
  String get dreamYogaSignCatInnerAwareness => 'Conciencia interna';

  @override
  String get dreamYogaSignCatAction => 'Acción';

  @override
  String get dreamYogaSignCatForm => 'Forma';

  @override
  String get dreamYogaSignCatContext => 'Contexto';

  @override
  String get dreamYogaStageRecall => 'Recuerdo';

  @override
  String get dreamYogaStageRecognition => 'Reconocimiento';

  @override
  String get dreamYogaStageStabilization => 'Estabilización';

  @override
  String get dreamYogaStageTransformation => 'Transformación';

  @override
  String get dreamYogaStageIllusoryEmptiness => 'Naturaleza ilusoria';

  @override
  String get dreamYogaStageClearLightSleep => 'Luz clara en sueño profundo';

  @override
  String get dreamYogaCaptureModeText => 'Texto';

  @override
  String get dreamYogaCaptureModeDictation => 'Dictado en dispositivo';

  @override
  String get dreamYogaCaptureModeAudioLocal => 'Nota de voz local';

  @override
  String get dreamYogaCaptureTitleNew => 'Registro al despertar';

  @override
  String get dreamYogaCaptureTitleEdit => 'Editar registro de sueño';

  @override
  String get dreamYogaCapturePrivacyNote =>
      'Solo visible para ti. Las notas de voz se quedan únicamente en este dispositivo y nunca se suben.';

  @override
  String get dreamYogaDictateOnDevice => 'Dictar (en dispositivo)';

  @override
  String get dreamYogaDictateStop => 'Detener dictado';

  @override
  String get dreamYogaSttUnavailableNotice =>
      'Dictado local no disponible en este dispositivo; usa el teclado o nota de voz local.';

  @override
  String get dreamYogaMicPermissionDenied =>
      'Permite el acceso al micrófono para usar la captura de voz local.';

  @override
  String get dreamYogaVoiceNoteStart => 'Nota de voz local';

  @override
  String dreamYogaVoiceNoteStop(int seconds) {
    return 'Detener ($seconds s)';
  }

  @override
  String get dreamYogaVoiceNoteReady => 'Nota de voz local adjunta';

  @override
  String get dreamYogaVoiceNotePlay => 'Reproducir';

  @override
  String get dreamYogaVoiceNotePause => 'Pausar';

  @override
  String get dreamYogaVoiceNoteRemove => 'Quitar audio';

  @override
  String get dreamYogaFieldTitleLabel => 'Título (opcional)';

  @override
  String get dreamYogaFieldTitleHint => 'Una frase breve para recordarlo...';

  @override
  String get dreamYogaFieldNarrativeLabel => 'Relato del sueño (opcional)';

  @override
  String get dreamYogaFieldNarrativeHint =>
      'Escribe imágenes, sensaciones o fragmentos...';

  @override
  String get dreamYogaSectionRecall => 'Nivel de recuerdo';

  @override
  String get dreamYogaSectionLucidity => 'Lucidez';

  @override
  String get dreamYogaSectionDreamSigns => 'Signos oníricos (LaBerge)';

  @override
  String get dreamYogaDreamSignHint => 'Agrega un signo onírico...';

  @override
  String get dreamYogaDreamSignAdd => 'Agregar';

  @override
  String get dreamYogaDreamSignSuggestions => 'Tus signos frecuentes';

  @override
  String get dreamYogaSectionPracticeStage => 'Etapa contemplativa (Wallace)';

  @override
  String get dreamYogaSectionContextToggles => 'Contexto de práctica';

  @override
  String get dreamYogaToggleNightRitual => 'Ritual nocturno';

  @override
  String get dreamYogaToggleMild => 'Intención MILD';

  @override
  String get dreamYogaToggleWbtb => 'WBTB';

  @override
  String get dreamYogaSaveEntryCta => 'Guardar sueño';

  @override
  String get dreamYogaEntrySaved => 'Sueño guardado en privado.';

  @override
  String get dreamYogaSaveError =>
      'No pudimos guardar en este momento. Intenta de nuevo.';

  @override
  String get dreamYogaDaytimeCounterTitle => 'Naturaleza ilusoria';

  @override
  String dreamYogaDaytimeChecksToday(int count) {
    return 'Pausas de naturaleza ilusoria hoy: $count';
  }

  @override
  String get dreamYogaDaytimeCheckCta => '¿Es esto un sueño? (+1)';

  @override
  String get dreamYogaDaytimePauseTitle => 'Pausa contemplativa de 15 segundos';

  @override
  String get dreamYogaDaytimePauseStart => 'Iniciar pausa de 15 s';

  @override
  String dreamYogaDaytimePauseRemaining(int seconds) {
    return '$seconds s restantes — descansa en presencia abierta';
  }

  @override
  String get dreamYogaDaytimePauseDone =>
      'Pausa completa. Lleva esta claridad contigo.';

  @override
  String get dreamYogaDaytimeNextPrompt => 'Otro recordatorio';

  @override
  String get dreamYogaProspectiveTitle =>
      'Memoria prospectiva — 4 objetivos de hoy';

  @override
  String get dreamYogaProspectiveSubtitle =>
      'Cada vez que notes uno de los eventos de hoy, haz una pausa y pregúntate si estás soñando.';

  @override
  String get dreamYogaTargetPending => 'Pendiente';

  @override
  String get dreamYogaTargetHit => '¡Lo noté!';

  @override
  String get dreamYogaTargetMissed => 'Se pasó';

  @override
  String get dreamYogaDaytimeRemindersCardTitle =>
      'Ventana de recordatorios diurnos';

  @override
  String dreamYogaDaytimeRemindersSummary(int count, int start, int end) {
    return '$count avisos/día · $start:00–$end:00';
  }

  @override
  String get dreamYogaDaytimeRemindersOff =>
      'Los recordatorios diurnos están desactivados';

  @override
  String get dreamYogaAdjustSettings => 'Ajustar';

  @override
  String get dreamYogaNightTabSummaryTitle => 'Ritual nocturno de hoy';

  @override
  String get dreamYogaNightTabSummaryBody =>
      'Prepara la postura del león durmiente, visualización en la garganta, intención MILD y dedicación de mérito en modo ultra-oscuro sin luz azul.';

  @override
  String get dreamYogaNightTabCompletedBadge => 'Completado esta noche';

  @override
  String get dreamYogaNightTabOpenCta => 'Abrir ritual nocturno';

  @override
  String get dreamYogaLinkedContentTitle => 'Enseñanzas vinculadas';

  @override
  String get dreamYogaLinkedAudiosLabel => 'Audios guiados';

  @override
  String get dreamYogaLinkedTextsLabel => 'Sadhanas y textos';

  @override
  String get dreamYogaLinkedJourneysLabel => 'Rutas guiadas';

  @override
  String get dreamYogaNightScreenTitle => 'Ritual nocturno';

  @override
  String get dreamYogaNightWbtbBanner =>
      'Despertar opcional WBTB — mantén la calma, renueva tu intención lúcida y vuelve con suavidad al descanso.';

  @override
  String dreamYogaNightStepTimerStart(int seconds) {
    return 'Temporizador suave ($seconds s)';
  }

  @override
  String dreamYogaNightStepTimerRunning(int seconds) {
    return '$seconds s restantes';
  }

  @override
  String get dreamYogaNightStepTimerStop => 'Detener';

  @override
  String get dreamYogaNightMildFocusLabel =>
      'Signo onírico para tu MILD de hoy';

  @override
  String get dreamYogaNightMildFocusHint =>
      'Ej. volar, lugar conocido, emoción súbita...';

  @override
  String get dreamYogaNightMildSuggestedHint =>
      'Sugerido a partir de tus signos oníricos frecuentes';

  @override
  String get dreamYogaNightMildAffirmationToggle =>
      'Intención MILD establecida: «La próxima vez que sueñe, recordaré que estoy soñando».';

  @override
  String get dreamYogaNightDedicationToggle =>
      'Dedicación de mérito realizada por el beneficio de todos los seres';

  @override
  String get dreamYogaNightWbtbToggleTitle =>
      'Despertar opcional WBTB esta noche';

  @override
  String dreamYogaNightWbtbToggleSubtitle(int hours, int minutes) {
    return 'Recordatorio local de una sola noche en este dispositivo tras $hours h $minutes min.';
  }

  @override
  String get dreamYogaNightSaveCta => 'Guardar ritual de esta noche';

  @override
  String get dreamYogaNightSaved => 'Ritual de esta noche guardado.';

  @override
  String get dreamYogaNightSavedWbtbArmed =>
      'Ritual guardado y recordatorio local WBTB armado solo para esta noche.';

  @override
  String get dreamYogaWbtbConsentTitle =>
      'Cuidado del sueño y despertar opcional WBTB';

  @override
  String get dreamYogaWbtbConsentDisclosure =>
      'Esto programa un recordatorio local de una sola noche únicamente en este dispositivo. No detecta fases del sueño ni REM. Puedes desactivarlo cuando quieras.';

  @override
  String get dreamYogaWbtbConsentAccept => 'Entiendo y acepto activar';

  @override
  String get dreamYogaPatternsPrivacyNote =>
      '100 % privado — solo tú puedes ver tus patrones y estadísticas oníricas.';

  @override
  String dreamYogaPatternsWindowDays(int days) {
    return '$days días';
  }

  @override
  String get dreamYogaMetricRecallRate => 'Tasa de recuerdo';

  @override
  String dreamYogaMetricRecallDetail(int recalled, int total) {
    return '$recalled de $total registros';
  }

  @override
  String get dreamYogaMetricStreak => 'Racha de recuerdo';

  @override
  String dreamYogaMetricStreakDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get dreamYogaMetricLucid => 'Lúcidos y luz clara';

  @override
  String dreamYogaMetricPreLucidDetail(int count) {
    return '$count semi-lúcidos';
  }

  @override
  String get dreamYogaMetricProspective => 'Memoria prospectiva';

  @override
  String dreamYogaMetricProspectiveDetail(int hits, int total) {
    return '$hits de $total objetivos';
  }

  @override
  String get dreamYogaMetricDaytimeChecks => 'Pausas ilusorias';

  @override
  String get dreamYogaPatternsCategoriesTitle =>
      'Categorías de signos oníricos (LaBerge)';

  @override
  String get dreamYogaPatternsTopSignsTitle => 'Signos oníricos frecuentes';

  @override
  String get dreamYogaPatternsTopSignsEmpty =>
      'Agrega signos oníricos a tus registros para descubrir tus patrones recurrentes.';

  @override
  String get dreamYogaPatternsUseForMild => 'Usar en mi MILD';

  @override
  String get dreamYogaPatternsStagesTitle => 'Etapas contemplativas (Wallace)';

  @override
  String get dreamYogaSettingsTitle => 'Ajustes de Yoga de los Sueños';

  @override
  String get dreamYogaSettingsDaytimeSection => 'Recordatorios diurnos';

  @override
  String get dreamYogaSettingsDaytimeEnabled =>
      'Activar recordatorios de naturaleza ilusoria';

  @override
  String dreamYogaSettingsFrequency(int count) {
    return 'Frecuencia diaria: $count';
  }

  @override
  String get dreamYogaSettingsStartHour => 'Hora de inicio';

  @override
  String get dreamYogaSettingsEndHour => 'Hora de fin';

  @override
  String get dreamYogaSettingsDailyRemindersSection =>
      'Recordatorios de mañana y noche';

  @override
  String get dreamYogaSettingsMorningReminder =>
      'Recordatorio matutino de diario';

  @override
  String get dreamYogaSettingsNightReminder =>
      'Recordatorio de ritual nocturno';

  @override
  String get dreamYogaSettingsNotSet => 'Desactivado';

  @override
  String get dreamYogaSettingsClearTime => 'Quitar';

  @override
  String get dreamYogaSettingsExperienceSection =>
      'Descanso nocturno y captura';

  @override
  String get dreamYogaSettingsUltraDarkTitle =>
      'Modo ultra-oscuro sin luz azul';

  @override
  String get dreamYogaSettingsUltraDarkSubtitle =>
      'Usa tonos ámbar oscuros al despertar y en el ritual nocturno para cuidar tu descanso.';

  @override
  String get dreamYogaSettingsPreferredCapture => 'Modo de captura preferido';

  @override
  String get dreamYogaSettingsWbtbSection => 'Despertar opcional WBTB';

  @override
  String get dreamYogaSettingsWbtbOptIn =>
      'Permitir recordatorio opcional WBTB';

  @override
  String get dreamYogaSettingsWbtbOptInSubtitle =>
      'Desactivado por defecto. Se arma únicamente por noche desde el ritual nocturno.';

  @override
  String dreamYogaSettingsWbtbDelay(int hours, int minutes) {
    return 'Tiempo tras acostarte: $hours h $minutes min';
  }

  @override
  String get dreamYogaSettingsSaveCta => 'Guardar ajustes';

  @override
  String get dreamYogaSettingsSaved =>
      'Ajustes de Yoga de los Sueños guardados.';

  @override
  String get dreamYogaSettingsWindowError =>
      'La hora de fin debe ser posterior a la hora de inicio.';
}
