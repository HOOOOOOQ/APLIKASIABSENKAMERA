'use strict';

const EARTH_RADIUS_M = 6371000;

function toRadians(degrees) {
  return (degrees * Math.PI) / 180;
}

/** Koordinat valid bila latitude ∈ [-90, 90] dan longitude ∈ [-180, 180]. */
function isValidCoordinate(latitude, longitude) {
  return (
    Number.isFinite(latitude) &&
    Number.isFinite(longitude) &&
    latitude >= -90 &&
    latitude <= 90 &&
    longitude >= -180 &&
    longitude <= 180
  );
}

/** Jarak garis lurus (great-circle) antara dua titik dalam meter. */
function haversineMeters(lat1, lon1, lat2, lon2) {
  if (!isValidCoordinate(lat1, lon1) || !isValidCoordinate(lat2, lon2)) {
    throw new TypeError('Koordinat tidak valid');
  }
  const dLat = toRadians(lat2 - lat1);
  const dLon = toRadians(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRadians(lat1)) * Math.cos(toRadians(lat2)) * Math.sin(dLon / 2) ** 2;
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return EARTH_RADIUS_M * c;
}

/** Geofence dianggap belum diatur bila titik pusatnya masih (0, 0). */
function isGeofenceConfigured(geofence) {
  if (!geofence) return false;
  const latitude = Number(geofence.latitude);
  const longitude = Number(geofence.longitude);
  if (!Number.isFinite(latitude) || !Number.isFinite(longitude)) return false;
  return !(latitude === 0 && longitude === 0);
}

/**
 * Jarak posisi user ke titik pusat geofence.
 * Mengembalikan `null` bila geofence belum diatur.
 */
function distanceToGeofence(position, geofence) {
  if (!isGeofenceConfigured(geofence)) return null;
  return haversineMeters(
    position.latitude,
    position.longitude,
    Number(geofence.latitude),
    Number(geofence.longitude),
  );
}

/** Apakah posisi berada di dalam radius geofence? */
function isInsideGeofence(position, geofence) {
  const distanceMeters = distanceToGeofence(position, geofence);
  if (distanceMeters === null) return false;
  return distanceMeters <= Number(geofence.radiusMeters);
}

module.exports = {
  EARTH_RADIUS_M,
  isValidCoordinate,
  haversineMeters,
  isGeofenceConfigured,
  distanceToGeofence,
  isInsideGeofence,
};
