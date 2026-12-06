"""Record logins and permission changes in the audit log."""

from django.contrib.auth import get_user_model
from django.contrib.auth.signals import user_logged_in, user_logged_out, user_login_failed
from django.db.models.signals import m2m_changed
from django.dispatch import receiver

from . import audit

User = get_user_model()


@receiver(user_logged_in)
def on_login(sender, request, user, **kwargs):
    audit.record("login", actor=user, request=request)


@receiver(user_logged_out)
def on_logout(sender, request, user, **kwargs):
    audit.record("logout", actor=user, request=request)


@receiver(user_login_failed)
def on_login_failed(sender, credentials, request=None, **kwargs):
    # Never store the password. The username is what an investigator needs.
    audit.record("login.failed", request=request, username=credentials.get("username", ""))


def _on_permissions_changed(sender, instance, action, pk_set, **kwargs):
    if action in {"post_add", "post_remove", "post_clear"}:
        audit.record(
            f"permissions.{action.removeprefix('post_')}",
            target=f"user:{instance.pk}",
            via=sender._meta.label,
            ids=sorted(pk_set or []),
        )


m2m_changed.connect(_on_permissions_changed, sender=User.groups.through)
m2m_changed.connect(_on_permissions_changed, sender=User.user_permissions.through)
