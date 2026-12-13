package com.ga.math;

import android.app.backup.BackupAgent;
import android.app.backup.BackupDataInput;
import android.app.backup.BackupDataOutput;
import android.os.ParcelFileDescriptor;

import androidx.annotation.NonNull;

/**
 * After Android finishes copying the app onto a new device, reads the restore
 * key and leaves the Google subject for the next launch.
 */
public class RestoreBackupAgent extends BackupAgent {
    @Override
    public void onBackup(
            ParcelFileDescriptor oldState,
            BackupDataOutput data,
            ParcelFileDescriptor newState
    ) {
        // File backup is fullBackupOnly. This key-value callback stays empty.
    }

    @Override
    public void onRestore(
            BackupDataInput data,
            int appVersionCode,
            ParcelFileDescriptor newState
    ) {
        // File backup is fullBackupOnly. The key is read in onRestoreFinished.
    }

    @Override
    public void onRestoreFinished() {
        super.onRestoreFinished();
        RestoreCredentials.restoreDuringSetup(this);
    }
}
