enum SaveBannerState { clear, retrying, failedWillRetry }

typedef SaveErrorHandler = void Function(SaveBannerState state);
