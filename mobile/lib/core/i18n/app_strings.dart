import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/values/domain_values.dart';

// Bilingual (es / en) localized strings dictionary for mobile screens.
// Traceability: [REQ-USER-002]
class AppStrings {
  final String locale;
  final String signInTitle;
  final String emailLabel;
  final String passwordLabel;
  final String showPasswordLabel;
  final String hidePasswordLabel;
  final String usernameLabel;
  final String signInButton;
  final String signingInButton;
  final String signUpLink;
  final String signUpTitle;
  final String signUpButton;
  final String signingUpButton;
  final String termsAcceptedLabel;
  final String forgotPasswordLink;
  final String passwordResetTitle;
  final String passwordResetSubmitButton;
  final String passwordResetSubmittingButton;
  final String restoreAccountLink;
  final String accountRestoreTitle;
  final String accountRestoreSubmitButton;
  final String accountRestoreSubmittingButton;
  final String accountRestoreSubtitle;
  final String navFriends;
  final String navSearch;
  final String navReservations;
  final String navNotifications;
  final String navProfile;
  final String navWishlists;
  final String navAdd;
  final String navAccount;
  final String eventsHomeHeading;
  final String eventsHomeEmpty;
  final String eventsHomeEmptyCta;
  final String eventsHomeView;
  final String eventsHomeTruncated;
  final String eventsHomeUpcoming;
  final String addNewList;
  final String addNewGift;
  final String giftPickerEmpty;
  final String navShared;
  final String myWishlistsTitle;
  final String sharedWithMeTitle;
  final String friendWishlistsTitle;
  final String wishlistDetailTitle;
  final String wishlistTitleLabel;
  final String eventDateLabel;
  final String clearEventDateLabel;
  final String createWishlistButton;
  final String noWishlistsYet;
  final String noSharedWishlists;
  final String noFriendWishlists;
  final String wishlistEmptyShellHint;
  final String addItemButton;
  final String editItemTitle;
  final String itemTitleLabel;
  final String itemSpecsLabel;
  final String itemPriorityLabel;
  final String itemLinksLabel;
  final String itemPriceLabel;
  final String itemCurrencyLabel;
  final String pasteStoreUrlLabel;
  final String previewLinkButton;
  final String confirmPreviewButton;
  final String noItemsYet;
  final String saveItemButton;
  final String privacyModeLabel;
  final String privacyFriendsLabel;
  final String privacySharedLabel;
  final String secretLinkLabel;
  final String copySecretLinkButton;
  final String rotateSecretLinkButton;
  final String viewWishlistsAction;
  final String incomingRequestsTitle;
  final String myFriendsTitle;
  final String connectedFriendSubtitle;
  final String noConnections;
  final String searchInputLabel;
  final String searchButton;
  final String addFriendButton;
  final String antiStalkingSubtitle;
  final String blockUserAction;
  final String reportUserAction;
  final String reportWishlistAction;
  final String reportWishlistSuccess;
  final String reportWishlistDuplicate;
  final String reportWishlistUnavailable;
  final String reportReasonLabel;
  final String reportSubmitButton;
  final String rateLimitedError;
  final String signOutButton;
  final String softDeleteAccountButton;
  final String languageLabel;
  final String timeZoneLabel;
  final String photoHeading;
  final String photoUploadLabel;
  final String photoRemoveLabel;
  final String networkError;
  final String unauthorizedError;
  final String notFoundError;
  final String conflictError;
  final String invalidDataError;
  final String invalidInputError;
  final String genericError;
  final String myReservationsTitle;
  final String noReservationsYet;
  final String reserveButton;
  final String extendReservationButton;
  final String cancelReservationButton;
  final String markPurchasedButton;
  final String markDeliveredButton;
  final String markReceivedButton;
  final String confirmReceivedButton;
  final String thankYouOptionalLabel;
  final String receivedGiftsTitle;
  final String confirmVoidGiftsMessage;
  final String estimatedDateLabel;
  final String availabilityAvailable;
  final String availabilityReservedByMe;
  final String availabilityUnavailable;
  final String openMyReservationsAction;
  final String navInbox;
  final String inboxTitle;
  final String noNotificationsYet;
  final String notificationPrefsTitle;
  final String pushChannelLabel;
  final String emailChannelLabel;
  final String inAppChannelLabel;
  final String termsLinkLabel;
  final String privacyLinkLabel;
  final String openLegalLinkAction;
  final String addPhotosGalleryButton;
  final String addPhotoCameraButton;
  final String selectedPhotosLabel;
  final String shareRequireLoginSnack;
  final String shareCannotParseSnack;
  final String shareSkipPickerSnack;
  final String shareShowPickerSnack;
  final String sharePickWishlistTitle;
  final String deepLinkUnsupportedSnack;
  final String deepLinkRequireLoginSnack;
  final String shareNoWishlistsSnack;
  final String legalOpenFailedSnack;
  final String navActivities;
  final String activitiesTitle;
  final String activityBoardTitle;
  final String createActivityButton;
  final String noActivitiesYet;
  final String activityInviteAction;
  final String activityAcceptAction;
  final String activityDeclineAction;
  final String activityDrawAction;
  final String activityArrancarAction;
  final String activityLeaveAction;
  final String activityCancelAction;
  final String activityTransferAction;
  final String activityYourRecipientLabel;
  final String activityNeedsCureLabel;
  final String activityBlindBridgeAction;
  final String activityFullRedrawAction;
  final String activityPersonalWishlistsHeading;
  final String activityListsHeading;
  final String activityHideReceivedGiftTipLabel;
  final String activityReceivedGiftTipPrefix;
  final String activityModeSecretSantaLabel;
  final String activityModeOpenGiftingLabel;
  final String activityStatusOpenLabel;
  final String activityStatusSealedLabel;
  final String activityStatusCancelledLabel;
  final String dialogCancelLabel;
  final String dialogOkLabel;
  final String coGiftingLabel;
  final String coGiftingDescription;
  final String coGiftingStart;
  final String coGiftingLeave;
  final String emailConfirmBanner;
  final String emailConfirmResendButton;
  final String emailConfirmSocialLock;

  const AppStrings({
    required this.locale,
    required this.signInTitle,
    required this.emailLabel,
    required this.passwordLabel,
    required this.showPasswordLabel,
    required this.hidePasswordLabel,
    required this.usernameLabel,
    required this.signInButton,
    required this.signingInButton,
    required this.signUpLink,
    required this.signUpTitle,
    required this.signUpButton,
    required this.signingUpButton,
    required this.termsAcceptedLabel,
    required this.forgotPasswordLink,
    required this.passwordResetTitle,
    required this.passwordResetSubmitButton,
    required this.passwordResetSubmittingButton,
    required this.restoreAccountLink,
    required this.accountRestoreTitle,
    required this.accountRestoreSubmitButton,
    required this.accountRestoreSubmittingButton,
    required this.accountRestoreSubtitle,
    required this.navFriends,
    required this.navSearch,
    required this.navReservations,
    required this.navNotifications,
    required this.navProfile,
    required this.navWishlists,
    required this.navAdd,
    required this.navAccount,
    required this.eventsHomeHeading,
    required this.eventsHomeEmpty,
    required this.eventsHomeEmptyCta,
    required this.eventsHomeView,
    required this.eventsHomeTruncated,
    required this.eventsHomeUpcoming,
    required this.addNewList,
    required this.addNewGift,
    required this.giftPickerEmpty,
    required this.navShared,
    required this.myWishlistsTitle,
    required this.sharedWithMeTitle,
    required this.friendWishlistsTitle,
    required this.wishlistDetailTitle,
    required this.wishlistTitleLabel,
    required this.eventDateLabel,
    required this.clearEventDateLabel,
    required this.createWishlistButton,
    required this.noWishlistsYet,
    required this.noSharedWishlists,
    required this.noFriendWishlists,
    required this.wishlistEmptyShellHint,
    required this.addItemButton,
    required this.editItemTitle,
    required this.itemTitleLabel,
    required this.itemSpecsLabel,
    required this.itemPriorityLabel,
    required this.itemLinksLabel,
    required this.itemPriceLabel,
    required this.itemCurrencyLabel,
    required this.pasteStoreUrlLabel,
    required this.previewLinkButton,
    required this.confirmPreviewButton,
    required this.noItemsYet,
    required this.saveItemButton,
    required this.privacyModeLabel,
    required this.privacyFriendsLabel,
    required this.privacySharedLabel,
    required this.secretLinkLabel,
    required this.copySecretLinkButton,
    required this.rotateSecretLinkButton,
    required this.viewWishlistsAction,
    required this.incomingRequestsTitle,
    required this.myFriendsTitle,
    required this.connectedFriendSubtitle,
    required this.noConnections,
    required this.searchInputLabel,
    required this.searchButton,
    required this.addFriendButton,
    required this.antiStalkingSubtitle,
    required this.blockUserAction,
    required this.reportUserAction,
    required this.reportWishlistAction,
    required this.reportWishlistSuccess,
    required this.reportWishlistDuplicate,
    required this.reportWishlistUnavailable,
    required this.reportReasonLabel,
    required this.reportSubmitButton,
    required this.rateLimitedError,
    required this.signOutButton,
    required this.softDeleteAccountButton,
    required this.languageLabel,
    required this.timeZoneLabel,
    required this.photoHeading,
    required this.photoUploadLabel,
    required this.photoRemoveLabel,
    required this.networkError,
    required this.unauthorizedError,
    required this.notFoundError,
    required this.conflictError,
    required this.invalidDataError,
    required this.invalidInputError,
    required this.genericError,
    required this.myReservationsTitle,
    required this.noReservationsYet,
    required this.reserveButton,
    required this.extendReservationButton,
    required this.cancelReservationButton,
    required this.markPurchasedButton,
    required this.markDeliveredButton,
    required this.markReceivedButton,
    required this.confirmReceivedButton,
    required this.thankYouOptionalLabel,
    required this.receivedGiftsTitle,
    required this.confirmVoidGiftsMessage,
    required this.estimatedDateLabel,
    required this.availabilityAvailable,
    required this.availabilityReservedByMe,
    required this.availabilityUnavailable,
    required this.openMyReservationsAction,
    required this.navInbox,
    required this.inboxTitle,
    required this.noNotificationsYet,
    required this.notificationPrefsTitle,
    required this.pushChannelLabel,
    required this.emailChannelLabel,
    required this.inAppChannelLabel,
    required this.termsLinkLabel,
    required this.privacyLinkLabel,
    required this.openLegalLinkAction,
    required this.addPhotosGalleryButton,
    required this.addPhotoCameraButton,
    required this.selectedPhotosLabel,
    required this.shareRequireLoginSnack,
    required this.shareCannotParseSnack,
    required this.shareSkipPickerSnack,
    required this.shareShowPickerSnack,
    required this.sharePickWishlistTitle,
    required this.deepLinkUnsupportedSnack,
    required this.deepLinkRequireLoginSnack,
    required this.shareNoWishlistsSnack,
    required this.legalOpenFailedSnack,
    required this.navActivities,
    required this.activitiesTitle,
    required this.activityBoardTitle,
    required this.createActivityButton,
    required this.noActivitiesYet,
    required this.activityInviteAction,
    required this.activityAcceptAction,
    required this.activityDeclineAction,
    required this.activityDrawAction,
    required this.activityArrancarAction,
    required this.activityLeaveAction,
    required this.activityCancelAction,
    required this.activityTransferAction,
    required this.activityYourRecipientLabel,
    required this.activityNeedsCureLabel,
    required this.activityBlindBridgeAction,
    required this.activityFullRedrawAction,
    required this.activityPersonalWishlistsHeading,
    required this.activityListsHeading,
    required this.activityHideReceivedGiftTipLabel,
    required this.activityReceivedGiftTipPrefix,
    required this.activityModeSecretSantaLabel,
    required this.activityModeOpenGiftingLabel,
    required this.activityStatusOpenLabel,
    required this.activityStatusSealedLabel,
    required this.activityStatusCancelledLabel,
    required this.dialogCancelLabel,
    required this.dialogOkLabel,
    required this.coGiftingLabel,
    required this.coGiftingDescription,
    required this.coGiftingStart,
    required this.coGiftingLeave,
    required this.emailConfirmBanner,
    required this.emailConfirmResendButton,
    required this.emailConfirmSocialLock,
  });

  // [REQ-USER-002] Resolves localized strings for 'es' (default) or 'en'.
  // Countdown copy for events-home cards (past / today / future).
  String daysUntilLabel(int days) {
    final en = locale.startsWith('en');
    if (days < 0) {
      final n = -days;
      if (en) return n == 1 ? '1 day ago' : '$n days ago';
      return n == 1 ? 'Hace 1 día' : 'Hace $n días';
    }
    if (days == 0) return en ? 'Today' : 'Hoy';
    if (en) return days == 1 ? '1 day left' : '$days days left';
    return days == 1 ? 'Falta 1 día' : 'Faltan $days días';
  }

  factory AppStrings.forLocale(String rawLocale) {
    final normalized = rawLocale.trim().toLowerCase();
    return normalized == 'en' ? _en : _es;
  }

  // [REQ-DISC-001] Localized label for a ReportReasonVo (wire codes stay English).
  String reportReasonLabelFor(ReportReasonVo reason) {
    switch (reason.value) {
      case 'spam':
        return locale == 'en' ? 'Spam' : 'Spam';
      case 'harassment':
        return locale == 'en' ? 'Harassment' : 'Acoso';
      case 'impersonation':
        return locale == 'en' ? 'Impersonation' : 'Suplantación';
      case 'inappropriate_content':
        return locale == 'en' ? 'Inappropriate content' : 'Contenido inapropiado';
      case 'scam':
        return locale == 'en' ? 'Scam' : 'Estafa';
      default:
        return reason.value;
    }
  }

  // [REQ-NOTIF-001] Simplified avisos masters (phone / email / reminders).
  String get notificationRemindersLabel =>
      locale == 'en' ? 'Reminders' : 'Recordatorios';
  String get notificationMasterPushHelp => locale == 'en'
      ? 'Alerts on this phone'
      : 'Avisos en este teléfono';
  String get notificationMasterEmailHelp => locale == 'en'
      ? 'Alerts by email'
      : 'Avisos por correo';
  String get notificationMasterRemindersHelp => locale == 'en'
      ? 'Event and list reminders in the app'
      : 'Recordatorios de eventos y listas en la app';

  // [REQ-USER-005] Dedicated profile photo failure copy (permission / network / size).
  String get profilePhotoPermissionError => locale == 'en'
      ? 'We need permission to access your photos.'
      : 'Necesitamos permiso para acceder a tus fotos.';
  String get profilePhotoNetworkError => locale == 'en'
      ? 'Could not upload the photo. Check your network and try again.'
      : 'No se pudo subir la foto. Revisa tu red e inténtalo de nuevo.';

  // [REQ-USER-005] Maps gallery/upload failures to readable photo-specific copy.
  String profilePhotoErrorMessage(Object error) {
    if (error is ApiException) {
      if (error.statusCode == 0) return profilePhotoNetworkError;
      if (error.statusCode == 422) {
        final mapped = errorMessage(error);
        if (mapped != invalidDataError && mapped != genericError) return mapped;
      }
      if (error.statusCode >= 500 || error.statusCode == 503) {
        return profilePhotoNetworkError;
      }
    }
    final raw = error.toString().toLowerCase();
    if (raw.contains('permission') || raw.contains('permiso') || raw.contains('accessdenied')) {
      return profilePhotoPermissionError;
    }
    if (raw.contains('socket') || raw.contains('network') || raw.contains('timeout')) {
      return profilePhotoNetworkError;
    }
    return errorMessage(error);
  }

  // [REQ-ITEM-006] Store name sits beside title; never use store as the gift title.
  String get itemStoreLabel => locale == 'en' ? 'Store' : 'Tienda';

  // [REQ-ITEM-006] Clear Spanish/English copy when a retailer blocks scraping.
  String get linkPreviewBlockedError => locale == 'en'
      ? 'We could not load a preview for this store. Fill in the details manually.'
      : 'No pudimos cargar la vista previa de esta tienda. Completa los datos a mano.';

  // [REQ-ITEM-006] Parity with api.v1.errors.invalid_url / Hotwire 422 preview.
  String get linkPreviewInvalidUrlError =>
      locale == 'en' ? 'Invalid url' : 'URL inválida';

  // [REQ-ITEM-003] Display label for stored priority enum (never show raw English keys in UI).
  String priorityLabel(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'low':
        return locale == 'en' ? 'Low' : 'Baja';
      case 'medium':
        return locale == 'en' ? 'Medium' : 'Media';
      case 'high':
        return locale == 'en' ? 'High' : 'Alta';
      case 'must_have':
        return locale == 'en' ? 'Must have' : 'Imprescindible';
      default:
        return raw;
    }
  }

  // [REQ-USER-002] Maps any thrown error to a friendly localized message, so raw
  // technical text (ApiException(...), ArgumentError: ...) never reaches the user.
  String errorMessage(Object error) {
    if (error is ApiException) return _messageForApiException(error);
    if (error is ArgumentError) return invalidInputError;
    return genericError;
  }

  String _messageForApiException(ApiException error) {
    switch (error.statusCode) {
      case 0:
        return networkError;
      case 401:
        return unauthorizedError;
      case 404:
        return notFoundError;
      case 409:
        return conflictError;
      case 422:
        // Prefer localized server copy (e.g. photo_*); never re-leak technical strings.
        final serverMessage = error.message.trim();
        if (_isSafeServerValidationMessage(serverMessage)) {
          return serverMessage;
        }
        return invalidDataError;
      case 429:
        return rateLimitedError;
      default:
        return genericError;
    }
  }

  // Rejects terse/technical 422 bodies (preconditions, Vips, short English codes).
  static bool _isSafeServerValidationMessage(String message) {
    if (message.length < 20) return false;
    final lower = message.toLowerCase();
    const banned = [
      'pre-condition',
      'post-condition',
      'exception',
      'argumenterror',
      'vips',
      'imageprocessing',
      'stack trace',
    ];
    if (banned.any(lower.contains)) return false;
    // All-lowercase terse codes like "reservation required" stay masked.
    if (RegExp(r'^[a-z0-9_ :\-]+$').hasMatch(message)) return false;
    return true;
  }

  static const AppStrings _es = AppStrings(
    locale: 'es',
    signInTitle: 'Iniciar Sesión',
    emailLabel: 'Correo electrónico',
    passwordLabel: 'Contraseña',
    showPasswordLabel: 'Mostrar contraseña',
    hidePasswordLabel: 'Ocultar contraseña',
    usernameLabel: '@username',
    signInButton: 'Entrar',
    signingInButton: 'Ingresando...',
    signUpLink: 'Crear una cuenta',
    signUpTitle: 'Crear Cuenta',
    signUpButton: 'Registrarme',
    signingUpButton: 'Registrando...',
    termsAcceptedLabel: 'Acepto los Términos de Uso',
    forgotPasswordLink: '¿Olvidaste tu contraseña?',
    passwordResetTitle: 'Restablecer Contraseña',
    passwordResetSubmitButton: 'Enviar instrucciones',
    passwordResetSubmittingButton: 'Enviando...',
    restoreAccountLink: 'Restaurar cuenta desactivada',
    accountRestoreTitle: 'Restaurar Cuenta',
    accountRestoreSubmitButton: 'Restaurar cuenta',
    accountRestoreSubmittingButton: 'Restaurando...',
    accountRestoreSubtitle:
        'Puedes restaurar tu cuenta dentro de los 30 días posteriores a la desactivación.',
    navFriends: 'Amigos',
    navSearch: 'Buscar',
    navReservations: 'Reservaciones',
    navNotifications: 'Avisos',
    navProfile: 'Perfil',
    navWishlists: 'Listas',
    navAdd: 'Agregar',
    navAccount: 'Mi cuenta',
    eventsHomeHeading: 'Eventos',
    eventsHomeEmpty: 'Aún no hay eventos con fecha. Crea una lista con fecha para verla aquí.',
    eventsHomeEmptyCta: 'Crear lista',
    eventsHomeView: 'Ver',
    eventsHomeTruncated: 'Hay más eventos este día; se muestran los primeros 100.',
    eventsHomeUpcoming: 'Próximos eventos',
    addNewList: 'Nueva lista',
    addNewGift: 'Nuevo regalo',
    giftPickerEmpty: 'Primero crea una lista para poder agregar un regalo.',
    navShared: 'Compartidas',
    myWishlistsTitle: 'Mis listas de deseos',
    sharedWithMeTitle: 'Compartidas conmigo',
    friendWishlistsTitle: 'Listas del amigo',
    wishlistDetailTitle: 'Lista de deseos',
    wishlistTitleLabel: 'Título de la lista',
    eventDateLabel: 'Fecha del evento (opcional)',
    clearEventDateLabel: 'Quitar fecha',
    createWishlistButton: 'Crear lista',
    noWishlistsYet: 'Aún no tienes listas',
    noSharedWishlists: 'Nadie ha compartido listas contigo todavía',
    noFriendWishlists: 'No hay listas visibles',
    wishlistEmptyShellHint: 'Agrega regalos a esta lista.',
    addItemButton: 'Agregar regalo',
    editItemTitle: 'Editar regalo',
    itemTitleLabel: 'Título',
    itemSpecsLabel: 'Especificaciones (color, talla, variante)',
    itemPriorityLabel: 'Prioridad',
    itemLinksLabel: 'Enlaces de compra (uno por línea)',
    itemPriceLabel: 'Precio (centavos, opcional)',
    itemCurrencyLabel: 'Moneda (USD, CRC…)',
    pasteStoreUrlLabel: 'Pegar enlace de tienda',
    previewLinkButton: 'Vista previa',
    confirmPreviewButton: 'Usar vista previa',
    noItemsYet: 'Aún no hay regalos',
    saveItemButton: 'Guardar regalo',
    privacyModeLabel: 'Privacidad',
    privacyFriendsLabel: 'Amigos',
    privacySharedLabel: 'Compartida',
    secretLinkLabel: 'Enlace secreto',
    copySecretLinkButton: 'Copiar enlace',
    rotateSecretLinkButton: 'Rotar enlace',
    viewWishlistsAction: 'Ver listas',
    incomingRequestsTitle: 'Solicitudes Recibidas',
    myFriendsTitle: 'Mis Amigos',
    connectedFriendSubtitle: 'Amigo conectado',
    noConnections: 'Aún no tienes conexiones',
    searchInputLabel: 'Buscar por @username',
    searchButton: 'Buscar',
    addFriendButton: 'Agregar',
    antiStalkingSubtitle: 'Solo perfil básico visible (Anti-Stalking)',
    blockUserAction: 'Bloquear usuario',
    reportUserAction: 'Reportar usuario',
    reportWishlistAction: 'Reportar lista',
    reportWishlistSuccess: 'Reporte enviado. Gracias.',
    reportWishlistDuplicate: 'Ya reportaste esta lista.',
    reportWishlistUnavailable: 'Esta lista no está disponible.',
    reportReasonLabel: 'Motivo',
    reportSubmitButton: 'Enviar reporte',
    rateLimitedError: 'Demasiadas solicitudes. Espera unos minutos.',
    signOutButton: 'Cerrar Sesión',
    softDeleteAccountButton: 'Desactivar Cuenta (30 días para restaurar)',
    languageLabel: 'Idioma',
    timeZoneLabel: 'Zona horaria',
    photoHeading: 'Foto de perfil',
    photoUploadLabel: 'Subir foto',
    photoRemoveLabel: 'Quitar foto',
    networkError: 'No hay conexión con el servidor. Revisa tu internet e inténtalo de nuevo.',
    unauthorizedError: 'Credenciales inválidas o sesión expirada.',
    notFoundError: 'No se encontró lo que buscabas.',
    conflictError: 'Esta acción ya se realizó o está duplicada.',
    invalidDataError: 'Los datos enviados no son válidos.',
    invalidInputError: 'Revisa los datos ingresados.',
    genericError: 'Algo salió mal. Inténtalo de nuevo.',
    myReservationsTitle: 'Mis reservaciones',
    noReservationsYet: 'Aún no tienes reservaciones',
    reserveButton: 'Reservar',
    extendReservationButton: 'Extender',
    cancelReservationButton: 'Cancelar reservación',
    markPurchasedButton: 'Marcar como comprado',
    markDeliveredButton: 'Marcar como entregado',
    markReceivedButton: 'Ya recibí esto',
    confirmReceivedButton: 'Confirmar recepción',
    thankYouOptionalLabel: 'Nota de agradecimiento opcional',
    receivedGiftsTitle: 'Regalos recibidos',
    confirmVoidGiftsMessage: 'Tienes un regalo abierto. Confirma para anularlo al bloquear/deshacer amistad.',
    estimatedDateLabel: 'Fecha estimada',
    availabilityAvailable: 'Disponible',
    availabilityReservedByMe: 'Reservado por mí',
    availabilityUnavailable: 'No disponible',
    openMyReservationsAction: 'Mis reservaciones',
    navInbox: 'Avisos',
    inboxTitle: 'Avisos',
    noNotificationsYet: 'Aún no tienes avisos',
    notificationPrefsTitle: 'Preferencias de avisos',
    pushChannelLabel: 'Teléfono',
    emailChannelLabel: 'Correo',
    inAppChannelLabel: 'Campanita',
    termsLinkLabel: 'Términos de uso',
    privacyLinkLabel: 'Privacidad',
    openLegalLinkAction: 'Abrir',
    addPhotosGalleryButton: 'Galería',
    addPhotoCameraButton: 'Cámara',
    selectedPhotosLabel: 'Fotos listas',
    shareRequireLoginSnack: 'Inicia sesión para agregar el enlace compartido',
    shareCannotParseSnack: 'No se encontró un enlace en el texto compartido',
    shareSkipPickerSnack: 'Enlace listo para tu última lista',
    shareShowPickerSnack: 'Enlace listo — elige una lista',
    sharePickWishlistTitle: 'Elige una lista',
    deepLinkUnsupportedSnack: 'Este enlace no está soportado en la app',
    deepLinkRequireLoginSnack: 'Inicia sesión para ver el perfil del amigo',
    shareNoWishlistsSnack: 'Crea una lista antes de agregar el enlace compartido',
    navActivities: 'Actividades',
    activitiesTitle: 'Mis actividades',
    activityBoardTitle: 'Tablero de actividad',
    createActivityButton: 'Crear actividad',
    noActivitiesYet: 'Aún no tienes actividades',
    activityInviteAction: 'Invitar',
    activityAcceptAction: 'Aceptar invitación',
    activityDeclineAction: 'Rechazar',
    activityDrawAction: 'Sortear',
    activityArrancarAction: 'Arrancar',
    activityLeaveAction: 'Salirme',
    activityCancelAction: 'Cancelar actividad',
    activityTransferAction: 'Transferir dueño',
    activityYourRecipientLabel: 'Le regalas a',
    activityNeedsCureLabel: 'Hay que reparar el sorteo',
    activityBlindBridgeAction: 'Puente ciego',
    activityFullRedrawAction: 'Volver a sortear',
    activityPersonalWishlistsHeading: 'Listas personales',
    activityListsHeading: 'Listas de la actividad',
    activityHideReceivedGiftTipLabel:
        'No mostrar a otros lo que ya recibí en actividades',
    activityReceivedGiftTipPrefix: 'Ya recibió',
    activityModeSecretSantaLabel: 'Amigo secreto',
    activityModeOpenGiftingLabel: 'Regalos abiertos',
    activityStatusOpenLabel: 'Abierta',
    activityStatusSealedLabel: 'Sellada',
    activityStatusCancelledLabel: 'Cancelada',
    legalOpenFailedSnack: 'No se pudo abrir el enlace',
    dialogCancelLabel: 'Cancelar',
    dialogOkLabel: 'OK',
    coGiftingLabel: 'Regalo en Equipo',
    coGiftingDescription:
        'Comparte la reserva de tu regalo e invita a tus amigos a participar. El costo total se dividirá en partes iguales entre todas las personas que se sumen. ¡Un regalo especial, hecho entre todos!',
    coGiftingStart: 'Iniciar Regalo en Equipo',
    coGiftingLeave: 'Salir del Regalo en Equipo',
    emailConfirmBanner:
        'Confirma tu correo para desbloquear buscar, amistades y actividades.',
    emailConfirmResendButton: 'Reenviar correo',
    emailConfirmSocialLock:
        'Confirma tu correo para usar buscar, amistades y actividades. Revisa tu bandeja o reenvía el correo.',
  );

  static const AppStrings _en = AppStrings(
    locale: 'en',
    signInTitle: 'Sign In',
    emailLabel: 'Email address',
    passwordLabel: 'Password',
    showPasswordLabel: 'Show password',
    hidePasswordLabel: 'Hide password',
    usernameLabel: '@username',
    signInButton: 'Sign In',
    signingInButton: 'Signing in...',
    signUpLink: 'Create an account',
    signUpTitle: 'Create Account',
    signUpButton: 'Sign Up',
    signingUpButton: 'Signing up...',
    termsAcceptedLabel: 'I accept the Terms of Use',
    forgotPasswordLink: 'Forgot your password?',
    passwordResetTitle: 'Reset Password',
    passwordResetSubmitButton: 'Send instructions',
    passwordResetSubmittingButton: 'Sending...',
    restoreAccountLink: 'Restore deactivated account',
    accountRestoreTitle: 'Restore Account',
    accountRestoreSubmitButton: 'Restore account',
    accountRestoreSubmittingButton: 'Restoring...',
    accountRestoreSubtitle:
        'You can restore your account within 30 days of deactivation.',
    navFriends: 'Friends',
    navSearch: 'Search',
    navReservations: 'Reservations',
    navNotifications: 'Notifications',
    navProfile: 'Profile',
    navWishlists: 'Lists',
    navAdd: 'Add',
    navAccount: 'My account',
    eventsHomeHeading: 'Events',
    eventsHomeEmpty: 'No dated events yet. Create a list with a date to see it here.',
    eventsHomeEmptyCta: 'Create list',
    eventsHomeView: 'View',
    eventsHomeTruncated: 'More events exist for this day; showing the first 100.',
    eventsHomeUpcoming: 'Upcoming events',
    addNewList: 'New list',
    addNewGift: 'New gift',
    giftPickerEmpty: 'Create a list first so you can add a gift.',
    navShared: 'Shared',
    myWishlistsTitle: 'My wishlists',
    sharedWithMeTitle: 'Shared with me',
    friendWishlistsTitle: "Friend's wishlists",
    wishlistDetailTitle: 'Wishlist',
    wishlistTitleLabel: 'Wishlist title',
    eventDateLabel: 'Event date (optional)',
    clearEventDateLabel: 'Clear date',
    createWishlistButton: 'Create list',
    noWishlistsYet: 'You have no wishlists yet',
    noSharedWishlists: 'Nothing shared with you yet',
    noFriendWishlists: 'No visible wishlists',
    wishlistEmptyShellHint: 'Add gifts to this list.',
    addItemButton: 'Add gift',
    editItemTitle: 'Edit gift',
    itemTitleLabel: 'Title',
    itemSpecsLabel: 'Specifications (color, size, variant)',
    itemPriorityLabel: 'Priority',
    itemLinksLabel: 'Purchase links (one per line)',
    itemPriceLabel: 'Price (cents, optional)',
    itemCurrencyLabel: 'Currency (USD, CRC…)',
    pasteStoreUrlLabel: 'Paste store link',
    previewLinkButton: 'Preview',
    confirmPreviewButton: 'Use preview',
    noItemsYet: 'No gifts yet',
    saveItemButton: 'Save gift',
    privacyModeLabel: 'Privacy',
    privacyFriendsLabel: 'Friends',
    privacySharedLabel: 'Shared',
    secretLinkLabel: 'Secret link',
    copySecretLinkButton: 'Copy link',
    rotateSecretLinkButton: 'Rotate link',
    viewWishlistsAction: 'View wishlists',
    incomingRequestsTitle: 'Incoming Requests',
    myFriendsTitle: 'My Friends',
    connectedFriendSubtitle: 'Connected friend',
    noConnections: 'You have no connections yet',
    searchInputLabel: 'Search by @username',
    searchButton: 'Search',
    addFriendButton: 'Add Friend',
    antiStalkingSubtitle: 'Basic profile card only (Anti-Stalking)',
    blockUserAction: 'Block user',
    reportUserAction: 'Report user',
    reportWishlistAction: 'Report list',
    reportWishlistSuccess: 'Report submitted. Thank you.',
    reportWishlistDuplicate: 'You already reported this list.',
    reportWishlistUnavailable: 'This list is unavailable.',
    reportReasonLabel: 'Reason',
    reportSubmitButton: 'Submit report',
    rateLimitedError: 'Too many requests. Please wait a few minutes.',
    signOutButton: 'Sign Out',
    softDeleteAccountButton: 'Deactivate Account (30-day restore window)',
    languageLabel: 'Language',
    timeZoneLabel: 'Time zone',
    photoHeading: 'Profile photo',
    photoUploadLabel: 'Upload photo',
    photoRemoveLabel: 'Remove photo',
    networkError: 'Cannot reach the server. Check your internet connection and try again.',
    unauthorizedError: 'Invalid credentials or expired session.',
    notFoundError: 'We could not find what you were looking for.',
    conflictError: 'This action was already done or is a duplicate.',
    invalidDataError: 'The submitted data is not valid.',
    invalidInputError: 'Please check the data you entered.',
    genericError: 'Something went wrong. Please try again.',
    myReservationsTitle: 'My reservations',
    noReservationsYet: 'You have no reservations yet',
    reserveButton: 'Reserve',
    extendReservationButton: 'Extend',
    cancelReservationButton: 'Cancel reservation',
    markPurchasedButton: 'Mark purchased',
    markDeliveredButton: 'Mark delivered',
    markReceivedButton: 'I already received this',
    confirmReceivedButton: 'Confirm receipt',
    thankYouOptionalLabel: 'Optional thank-you note',
    receivedGiftsTitle: 'Received Gifts',
    confirmVoidGiftsMessage: 'You have an open gift. Confirm to void it when blocking/unfriending.',
    estimatedDateLabel: 'Estimated date',
    availabilityAvailable: 'Available',
    availabilityReservedByMe: 'Reserved by me',
    availabilityUnavailable: 'Unavailable',
    openMyReservationsAction: 'My reservations',
    navInbox: 'Inbox',
    inboxTitle: 'Notifications',
    noNotificationsYet: 'No notifications yet',
    notificationPrefsTitle: 'Notification preferences',
    pushChannelLabel: 'Push',
    emailChannelLabel: 'Email',
    inAppChannelLabel: 'In-app',
    termsLinkLabel: 'Terms of Use',
    privacyLinkLabel: 'Privacy Policy',
    openLegalLinkAction: 'Open',
    addPhotosGalleryButton: 'Gallery',
    addPhotoCameraButton: 'Camera',
    selectedPhotosLabel: 'Photos ready',
    shareRequireLoginSnack: 'Sign in to add the shared link',
    shareCannotParseSnack: 'No link found in shared text',
    shareSkipPickerSnack: 'Shared link ready for your last list',
    shareShowPickerSnack: 'Shared link ready — pick a wishlist',
    sharePickWishlistTitle: 'Pick a wishlist',
    deepLinkUnsupportedSnack: 'This link is not supported in the app',
    deepLinkRequireLoginSnack: 'Sign in to open the friend profile',
    shareNoWishlistsSnack: 'Create a wishlist before adding the shared link',
    navActivities: 'Activities',
    activitiesTitle: 'My activities',
    activityBoardTitle: 'Activity board',
    createActivityButton: 'Create activity',
    noActivitiesYet: 'No activities yet',
    activityInviteAction: 'Invite',
    activityAcceptAction: 'Accept invite',
    activityDeclineAction: 'Decline',
    activityDrawAction: 'Draw',
    activityArrancarAction: 'Start activity',
    activityLeaveAction: 'Leave',
    activityCancelAction: 'Cancel activity',
    activityTransferAction: 'Transfer ownership',
    activityYourRecipientLabel: 'You give to',
    activityNeedsCureLabel: 'Draw needs repair',
    activityBlindBridgeAction: 'Blind bridge',
    activityFullRedrawAction: 'Full redraw',
    activityPersonalWishlistsHeading: 'Personal wishlists',
    activityListsHeading: 'Activity lists',
    activityHideReceivedGiftTipLabel:
        "Don't show others what I've already received in activities",
    activityReceivedGiftTipPrefix: 'Already received',
    activityModeSecretSantaLabel: 'Secret Santa',
    activityModeOpenGiftingLabel: 'Open gifting',
    activityStatusOpenLabel: 'Open',
    activityStatusSealedLabel: 'Sealed',
    activityStatusCancelledLabel: 'Cancelled',
    legalOpenFailedSnack: 'Could not open the link',
    dialogCancelLabel: 'Cancel',
    dialogOkLabel: 'OK',
    coGiftingLabel: 'Co-Gifting',
    coGiftingDescription:
        'Share your gift reservation and invite your friends to join in. The total cost will be split equally among everyone who participates. A special gift, made possible together!',
    coGiftingStart: 'Start Co-Gifting',
    coGiftingLeave: 'Leave Co-Gifting',
    emailConfirmBanner:
        'Confirm your email to unlock search, friendships, and activities.',
    emailConfirmResendButton: 'Resend email',
    emailConfirmSocialLock:
        'Confirm your email to use search, friendships, and activities. Check your inbox or resend the email.',
  );
}
