"""Create demo users for local development: ``make seed``."""

import os
import secrets

from django.conf import settings
from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand, CommandError


class Command(BaseCommand):
    help = "Create demo users (development only). Safe to run again."

    def handle(self, *args, **options):
        if not settings.DEBUG:
            raise CommandError("seed_demo needs DJANGO_DEBUG=true (it creates known users).")
        User = get_user_model()
        password = os.environ.get("DEMO_PASSWORD") or secrets.token_urlsafe(12)
        created = []
        for username, is_admin in (("demo-admin", True), ("demo-user", False)):
            user, was_created = User.objects.get_or_create(
                username=username,
                defaults={"is_staff": is_admin, "is_superuser": is_admin},
            )
            if was_created:
                user.set_password(password)
                user.save()
                created.append(username)
        if created:
            self.stdout.write(f"Created {', '.join(created)}. Password: {password}")
        else:
            self.stdout.write("Demo users already exist. Nothing changed.")
