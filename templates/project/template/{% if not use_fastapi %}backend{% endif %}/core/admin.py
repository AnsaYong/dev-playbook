from django.contrib import admin

from .models import AuditEvent


@admin.register(AuditEvent)
class AuditEventAdmin(admin.ModelAdmin):
    """Read-only: the database refuses changes anyway, this just keeps the buttons away."""

    list_display = ("created_at", "action", "actor_username", "target", "ip_address")
    list_filter = ("action",)
    search_fields = ("actor_username", "target")

    def has_add_permission(self, request):
        return False

    def has_change_permission(self, request, obj=None):
        return False

    def has_delete_permission(self, request, obj=None):
        return False
