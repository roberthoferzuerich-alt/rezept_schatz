import 'package:flutter_test/flutter_test.dart';
import 'package:rezept_schatz/state/app_state.dart';

void main() {
  group('Auth & Credential Persistence', () {
    test(
      'updateServerConfig keeps existing apiToken when email, password and serverUrl are unchanged',
      () async {
        final controller = RezeptSchatzController(enableStartupSync: false);
        await controller.reloadFromLocalStorage();

        final origName = controller.userName;
        final origEmail = controller.userEmail;
        final origPassword = controller.userPassword;
        final origToken = controller.apiToken;
        final origProdUrl = controller.prodServerUrl;

        try {
          controller.updateServerConfig(
            userEmail: 'test.robert@example.ch',
            userPassword: 'secret-password-1',
            prodServerUrl: 'https://rhz.internet-box.ch:8449',
            apiToken: 'valid-token-abc',
          );

          // Calling updateServerConfig with the exact same values must NOT wipe apiToken
          controller.updateServerConfig(
            userEmail: 'test.robert@example.ch',
            userPassword: 'secret-password-1',
            prodServerUrl: 'https://rhz.internet-box.ch:8449',
            useProdServer: true,
          );

          expect(controller.apiToken, 'valid-token-abc');
          expect(controller.userPassword, 'secret-password-1');
        } finally {
          controller.logout();
          controller.switchToFamilyUser(origName, origEmail, origPassword);
          controller.updateServerConfig(
            apiToken: origToken,
            prodServerUrl: origProdUrl,
          );
          await controller.persistToLocalStorage();
          controller.dispose();
        }
      },
    );

    test(
      'switchToFamilyUser preserves both password and token per user across reloads',
      () async {
        final controller = RezeptSchatzController(enableStartupSync: false);
        await controller.reloadFromLocalStorage();

        final origName = controller.userName;
        final origEmail = controller.userEmail;
        final origPassword = controller.userPassword;
        final origToken = controller.apiToken;

        try {
          controller.switchToFamilyUser(
            'Robert Hofer',
            'robert.test@example.ch',
            'pw-robert',
          );
          controller.updateServerConfig(apiToken: 'tok-robert');

          controller.switchToFamilyUser(
            'Annemarie Hofer',
            'annemarie.test@example.ch',
            'pw-annemarie',
          );
          controller.updateServerConfig(apiToken: 'tok-annemarie');

          // Switch back to Robert without passing password -> must restore saved password & token
          controller.switchToFamilyUser(
            'Robert Hofer',
            'robert.test@example.ch',
          );
          expect(controller.userPassword, 'pw-robert');
          expect(controller.apiToken, 'tok-robert');

          await controller.persistToLocalStorage();

          // Fresh controller must restore Robert's password & token from disk, and switching to Annemarie must also restore hers
          final reloaded = RezeptSchatzController(enableStartupSync: false);
          await reloaded.reloadFromLocalStorage();
          expect(reloaded.userPassword, 'pw-robert');
          expect(reloaded.apiToken, 'tok-robert');

          reloaded.switchToFamilyUser(
            'Annemarie Hofer',
            'annemarie.test@example.ch',
          );
          expect(reloaded.userPassword, 'pw-annemarie');
          expect(reloaded.apiToken, 'tok-annemarie');
          reloaded.dispose();
        } finally {
          controller.logout();
          controller.switchToFamilyUser(origName, origEmail, origPassword);
          controller.updateServerConfig(apiToken: origToken);
          await controller.persistToLocalStorage();
          controller.dispose();
        }
      },
    );
  });
}
