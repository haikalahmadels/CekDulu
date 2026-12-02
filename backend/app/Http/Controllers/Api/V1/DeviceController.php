<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DeviceToken;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/** API.md §10 */
class DeviceController extends Controller
{
    public function token(Request $request): Response
    {
        $data = $request->validate([
            'device_id' => ['required', 'uuid', 'in:'.$request->header('X-Device-Id')],
            'fcm_token' => ['required', 'string', 'max:512'],
        ]);
        // A token belongs to one account: after a sign-in switch the old owner stops getting pushes.
        DeviceToken::where('fcm_token', $data['fcm_token'])->where('user_id', '!=', $request->user()->id)->delete();
        DeviceToken::updateOrCreate(
            ['user_id' => $request->user()->id, 'device_id' => $data['device_id']],
            ['fcm_token' => $data['fcm_token'], 'last_seen_at' => now()],
        );

        return response()->noContent();
    }

    public function destroy(Request $request, string $deviceId): Response
    {
        DeviceToken::where('user_id', $request->user()->id)->where('device_id', $deviceId)->delete();

        return response()->noContent();
    }
}
