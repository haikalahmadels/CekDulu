<?php

namespace App\Enums;

/** Signal codes the server may return (API.md §8). Weights live in the rules pack. */
enum SignalCode: string
{
    case LinkSafeBrowsing = 'LINK_SAFEBROWSING';
    case LinkTyposquat = 'LINK_TYPOSQUAT';
    case LinkBrandImpersonation = 'LINK_BRAND_IMPERSONATION';
    case LinkApkDownload = 'LINK_APK_DOWNLOAD';
    case LinkHomograph = 'LINK_HOMOGRAPH';
    case LinkDomainVeryNew = 'LINK_DOMAIN_VERY_NEW';
    case LinkDomainNew = 'LINK_DOMAIN_NEW';
    case LinkIpHost = 'LINK_IP_HOST';
    case LinkFreeHostingBrand = 'LINK_FREE_HOSTING_BRAND';
    case LinkRiskyTld = 'LINK_RISKY_TLD';
    case LinkShortener = 'LINK_SHORTENER';
    case LinkLongRedirect = 'LINK_LONG_REDIRECT';
    case LinkNoHttps = 'LINK_NO_HTTPS';
    case LinkCredentialPath = 'LINK_CREDENTIAL_PATH';
    case LinkUnreachable = 'LINK_UNREACHABLE';
    case InfoOfficialDomain = 'INFO_OFFICIAL_DOMAIN';
    case ApkVtMalicious = 'APK_VT_MALICIOUS';
    case ApkVtFlagged = 'APK_VT_FLAGGED';
    case IdVerifiedReported = 'ID_VERIFIED_REPORTED';
    case IdReported2 = 'ID_REPORTED_2';
    case IdReported1 = 'ID_REPORTED_1';
    case IdUnderReview = 'ID_UNDER_REVIEW';
    case PhoneForeign = 'PHONE_FOREIGN';

    /** @param  array<string, mixed>  $evidence */
    public function signal(array $evidence = [], float $confidence = 1.0): array
    {
        return ['code' => $this->value, 'confidence' => $confidence, 'evidence' => (object) $evidence];
    }
}
