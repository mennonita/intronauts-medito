import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';

final meditoErrorWidgetProvider =
    Provider.family<MeditoErrorWidgetUIState, MeditoErrorWidgetUIState>((
      ref,
      data,
    ) {
      try {
        final brandedMessage = brandCopy(data.message);
        final appName = brandAppName();
        // Show downloads button for connectivity issues
        var shouldShowDownloads =
            data.shouldShowCheckDownloadButton ||
            data.message ==
                'Make sure you are connected to the internet to use Medito' ||
            data.message ==
                'Make sure you are connected to the internet to use Intronauts' ||
            brandedMessage ==
                'Make sure you are connected to the internet to use $appName' ||
            brandedMessage ==
                'Asegúrate de estar conectado a internet para usar $appName' ||
            data.message ==
                'Oops! It seems like there was an error. If the problem persists, Close the app and try again.';

        return MeditoErrorWidgetUIState(shouldShowDownloads, brandedMessage);
      } catch (e) {
        return MeditoErrorWidgetUIState(
          false,
          'An unknown error occurred. Either we\'re having issues or you\'re offline.',
        );
      }
    });

//ignore: prefer-match-file-name
class MeditoErrorWidgetUIState {
  final bool shouldShowCheckDownloadButton;
  final String message;

  MeditoErrorWidgetUIState(this.shouldShowCheckDownloadButton, this.message);
}
