package com.aletecnoapps.midnightrunout.googleidentity;

import android.os.CancellationSignal;
import android.util.Base64;

import androidx.credentials.Credential;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.CredentialOption;
import androidx.credentials.CustomCredential;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.exceptions.GetCredentialCancellationException;
import androidx.credentials.exceptions.GetCredentialException;
import androidx.credentials.exceptions.NoCredentialException;
import androidx.core.content.ContextCompat;

import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption;
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.security.SecureRandom;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;

/** Android Credential Manager bridge exposed to Godot as the GoogleIdentity singleton. */
public final class GoogleIdentityPlugin extends GodotPlugin {
    private static final SignalInfo SIGN_IN_SUCCEEDED = new SignalInfo(
            "sign_in_succeeded",
            String.class,
            String.class
    );
    private static final SignalInfo SIGN_IN_FAILED = new SignalInfo(
            "sign_in_failed",
            String.class,
            String.class
    );
    private static final SignalInfo SIGN_IN_CANCELED = new SignalInfo("sign_in_canceled");

    private CancellationSignal activeRequest;

    public GoogleIdentityPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return BuildConfig.GODOT_PLUGIN_NAME;
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        return new HashSet<>(Arrays.asList(
                SIGN_IN_SUCCEEDED,
                SIGN_IN_FAILED,
                SIGN_IN_CANCELED
        ));
    }

    @UsedByGodot
    public void signIn(String serverClientId) {
        requestCredential(serverClientId);
    }

    @UsedByGodot
    public void restoreSignIn(String serverClientId) {
        // Auto-select and immediately available credentials do not guarantee
        // absence of a sheet. Only an explicit signIn may invoke the manager.
        emitFailure("INTERACTION_REQUIRED", "Use o botao de login Google para reconectar esta conta.");
    }

    @Override
    public void onMainDestroy() {
        cancelActiveRequest();
        super.onMainDestroy();
    }

    private void requestCredential(String serverClientId) {
        if (serverClientId == null || serverClientId.trim().isEmpty()) {
            emitFailure("MISSING_CLIENT_ID", "OAuth Web Client ID ausente.");
            return;
        }
        runOnHostThread(() -> {
            cancelActiveRequest();
            activeRequest = new CancellationSignal();
            CredentialOption option = new GetSignInWithGoogleOption.Builder(serverClientId)
                            .setNonce(generateNonce())
                            .build();
            GetCredentialRequest.Builder requestBuilder = new GetCredentialRequest.Builder()
                    .addCredentialOption(option);
            GetCredentialRequest request = requestBuilder.build();
            CredentialManager.create(getActivity()).getCredentialAsync(
                    getActivity(),
                    request,
                    activeRequest,
                    ContextCompat.getMainExecutor(getActivity()),
                    new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                        @Override
                        public void onResult(GetCredentialResponse response) {
                            activeRequest = null;
                            handleCredential(response.getCredential());
                        }

                        @Override
                        public void onError(GetCredentialException error) {
                            activeRequest = null;
                            if (error instanceof GetCredentialCancellationException) {
                                emitSignal(SIGN_IN_CANCELED);
                            } else if (error instanceof NoCredentialException) {
                                emitFailure(
                                        "NO_CREDENTIAL",
                                        "Nenhuma conta Google autorizada foi encontrada."
                                );
                            } else {
                                CharSequence details = error.getErrorMessage();
                                emitFailure(
                                        error.getType(),
                                        details == null ? "" : details.toString()
                                );
                            }
                        }
                    }
            );
        });
    }

    private void handleCredential(Credential credential) {
        if (!(credential instanceof CustomCredential)
                || !GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL.equals(credential.getType())) {
            emitFailure(
                    "UNEXPECTED_CREDENTIAL",
                    "O Google retornou uma credencial incompativel."
            );
            return;
        }
        try {
            GoogleIdTokenCredential googleCredential =
                    GoogleIdTokenCredential.createFrom(credential.getData());
            String displayName = googleCredential.getDisplayName();
            emitSignal(
                    SIGN_IN_SUCCEEDED,
                    googleCredential.getIdToken(),
                    displayName == null ? "" : displayName
            );
        } catch (RuntimeException ignored) {
            emitFailure(
                    "INVALID_GOOGLE_CREDENTIAL",
                    "O Google retornou uma credencial invalida."
            );
        }
    }

    private void cancelActiveRequest() {
        if (activeRequest != null) {
            activeRequest.cancel();
            activeRequest = null;
        }
    }

    private void emitFailure(String code, String message) {
        emitSignal(
                SIGN_IN_FAILED,
                bounded(code, 64),
                bounded(message, 240)
        );
    }

    private static String bounded(String value, int maximumLength) {
        String safeValue = value == null ? "" : value;
        return safeValue.substring(0, Math.min(safeValue.length(), maximumLength));
    }

    private static String generateNonce() {
        byte[] bytes = new byte[32];
        new SecureRandom().nextBytes(bytes);
        return Base64.encodeToString(
                bytes,
                Base64.NO_WRAP | Base64.URL_SAFE | Base64.NO_PADDING
        );
    }
}
