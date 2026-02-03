package com.archko.flutter.example

import io.flutter.embedding.android.FlutterActivity

import android.Manifest
import android.app.AlertDialog
import android.app.Dialog
import android.net.Uri
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.Settings
import android.text.TextUtils
import android.util.Log
import androidx.annotation.RequiresApi

class MainActivity : FlutterActivity(), OnPermissionGranted  {

    companion object {

        private val TAG = "ChooseFile"

        const val PERMISSION_LENGTH = 2
        var STORAGE_PERMISSION = 0
        const val ALL_FILES_PERMISSION = 1
    }

    private val permissionCallbacks = arrayOfNulls<OnPermissionGranted>(PERMISSION_LENGTH)
    private var permissionDialog: Dialog? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        //checkForExternalPermission()
    }

    private fun checkForExternalPermission() {
        requestAllFilesAccess(this)
    }

    /*open fun requestStoragePermission(
        onPermissionGranted: OnPermissionGranted, isInitialStart: Boolean
    ) {
        val permission = Manifest.permission.WRITE_EXTERNAL_STORAGE
        permissionCallbacks[STORAGE_PERMISSION] = onPermissionGranted
        if (ActivityCompat.shouldShowRequestPermissionRationale(
                this,
                permission
            )
        ) {
            val builder: AlertDialog.Builder = AlertDialog.Builder(this)
            builder.setTitle("grant_files_permission")
                .setMessage("grant_files_permission")
                .setPositiveButton("grant_cancel") { _, _ ->
                    finish()
                }
                .setNegativeButton("grant_ok") { _, _ ->
                    ActivityCompat.requestPermissions(
                        this, arrayOf(permission), STORAGE_PERMISSION
                    )
                    permissionDialog?.run {
                        permissionDialog!!.dismiss()
                    }
                }
            builder.setCancelable(false)
            builder.create().show()
        } else if (isInitialStart) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(permission),
                STORAGE_PERMISSION
            )
        }
    }*/

    @RequiresApi(Build.VERSION_CODES.R)
    open fun requestAllFilesAccess(onPermissionGranted: OnPermissionGranted) {
        // 调用此方法时已经确认是 Android 11 及以上版本且没有管理权限
        val builder: AlertDialog.Builder = AlertDialog.Builder(this)
        builder.setTitle("grant_all_files_permission")
            .setMessage("grant_all_files_permission")
            .setPositiveButton("grant_cancel") { _, _ ->
                finish()
            }
            .setNegativeButton("grant_ok") { _, _ ->
                permissionCallbacks[ALL_FILES_PERMISSION] = onPermissionGranted
                try {
                    val intent =
                        Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION)
                            .setData(Uri.parse("package:$packageName"))
                    startActivity(intent)
                } catch (e: Exception) {
                    Log.e(
                        TAG,
                        "Failed to initial activity to grant all files access",
                        e
                    )
                }
            }
        builder.setCancelable(false)
        builder.create().show()
    }

    private fun isGranted(grantResults: IntArray): Boolean {
        return grantResults.size == 1 && grantResults[0] == PackageManager.PERMISSION_GRANTED
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == STORAGE_PERMISSION) {
            if (isGranted(grantResults)) {
                permissionCallbacks[STORAGE_PERMISSION]!!.onPermissionGranted()
                permissionCallbacks[STORAGE_PERMISSION] = null
            } else {
                permissionCallbacks[STORAGE_PERMISSION]?.let {
                    //requestStoragePermission(it, false)
                }
            }
        }
    }

    override fun onPermissionGranted() {

    }
}
